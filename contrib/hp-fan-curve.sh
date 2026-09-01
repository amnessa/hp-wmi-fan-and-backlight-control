#!/usr/bin/env bash
# Temperature-driven fan curve for the hp-wmi driver.
# The driver only accepts static RPM targets, so the curve lives here.
set -uo pipefail

CONF=/etc/hp-fan-curve.conf
[[ -r $CONF ]] && . "$CONF"

# Curve: "tempC:fan1_rpm:fan2_rpm", ascending by temp.
# The highest entry whose temp is <= current temp wins.
: "${CURVE:="0:0:0 45:1800:1900 55:2400:2500 65:3400:3600 75:4400:4600 85:5800:6100"}"
: "${INTERVAL:=5}"        # seconds between samples
: "${HYSTERESIS:=3}"      # degC you must drop below a step before stepping down

find_hwmon() {  # $1 = driver name
    local h
    for h in /sys/class/hwmon/hwmon*; do
        [[ -r $h/name ]] && [[ $(<"$h/name") == "$1" ]] && { echo "$h"; return 0; }
    done
    return 1
}

# hwmonN numbering is not stable across boots -- always resolve by name.
HP=$(find_hwmon hp)      || { echo "hp-wmi hwmon not found; is hp_wmi loaded?" >&2; exit 1; }
CPU=$(find_hwmon k10temp) || CPU=$(find_hwmon coretemp) || { echo "no CPU temp sensor" >&2; exit 1; }

MAX1=$(<"$HP/fan1_max"); MAX2=$(<"$HP/fan2_max")

cleanup() { echo 2 > "$HP/pwm1_enable" 2>/dev/null; exit 0; }
trap cleanup EXIT INT TERM   # hand the fans back to the firmware on stop

echo 1 > "$HP/pwm1_enable" || { echo "cannot enter manual mode" >&2; exit 1; }

cur_step=-1
while :; do
    temp=$(( $(<"$CPU/temp1_input") / 1000 ))

    step=0 i=0
    for e in $CURVE; do
        t=${e%%:*}
        (( temp >= t )) && step=$i
        (( i++ ))
    done

    # Only step down once we are HYSTERESIS degrees below the step we are on,
    # otherwise the fans oscillate around a threshold.
    if (( step < cur_step )); then
        set -- $CURVE
        eval "down=\${$((cur_step + 1))}"
        (( temp > ${down%%:*} - HYSTERESIS )) && step=$cur_step
    fi
    cur_step=$step

    set -- $CURVE
    eval "sel=\${$((step + 1))}"
    IFS=: read -r _ r1 r2 <<< "$sel"

    (( r1 > MAX1 )) && r1=$MAX1
    (( r2 > MAX2 )) && r2=$MAX2

    # Re-assert every tick: pwm1_enable can be reset by the EC or a resume.
    [[ $(<"$HP/pwm1_enable") == 1 ]] || echo 1 > "$HP/pwm1_enable"
    echo "$r1" > "$HP/fan1_target"
    echo "$r2" > "$HP/fan2_target"

    sleep "$INTERVAL"
done
