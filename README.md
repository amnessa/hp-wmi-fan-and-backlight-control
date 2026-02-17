## hp-wmi manual fan + keyboard RGB control

Fork of [TUXOV/hp-wmi-fan-and-backlight-control](https://github.com/TUXOV/hp-wmi-fan-and-backlight-control) with compatibility fixes for kernel 6.8+.

Manual fan control, keyboard RGB, and automatic thermal profile switching for supported HP laptops.

### Changes from upstream

- **Kernel 6.8 compatibility:** fixed WMI notify callback signature (`u32 value` API + `wmi_get_event_data()`), replaced `secs_to_jiffies()` (unavailable before 6.11) with `msecs_to_jiffies()`, fixed `platform_driver.remove` return type (`int` on 6.8, `void` on 6.12+), and added missing parentheses in fan hwmon write to silence `-Werror`.

> [!NOTE]
> **HP Victus 15:** HP did not mark manual fan control as supported on HP Victus 15 laptops, even though the hardware supports it. Load with `force_fan_control_support=true` to enable it:
>
> ```bash
> sudo insmod hp-wmi.ko force_fan_control_support=true
> ```

### Installation

#### Quick test (not permanent)
```bash
git clone <this-repo-url>
cd hp-wmi-fan-and-backlight-control
make
sudo rmmod hp_wmi 2>/dev/null || true
sudo modprobe platform_profile
sudo modprobe sparse-keymap
sudo modprobe led_class_multicolor
sudo insmod ./hp-wmi.ko
# or with forced fan control:
# sudo insmod ./hp-wmi.ko force_fan_control_support=true
```

#### DKMS (persistent across kernel updates)
```bash
git clone https://github.com/amnessa/hp-wmi-fan-and-backlight-control
cd hp-wmi-fan-and-backlight-control
make
sudo make install-dkms
```

#### Arch package
```bash
git clone https://github.com/amnessa/hp-wmi-fan-and-backlight-control
cd hp-wmi-fan-and-backlight-control
make install-arch
```

### Usage

#### Platform profiles (automatic thermal management)
The driver registers with Linux `platform_profile`, giving you automatic thermal profiles:

```bash
# See available profiles
cat /sys/firmware/acpi/platform_profile_choices
# e.g. low-power balanced performance

# Check current profile
cat /sys/firmware/acpi/platform_profile

# Switch profile
echo performance | sudo tee /sys/firmware/acpi/platform_profile
echo balanced | sudo tee /sys/firmware/acpi/platform_profile
```

On supported laptops, **Fn+P** cycles through profiles automatically.

#### Fan control
Fan mode is controlled via `pwm1_enable`:
- `0` = max fan speed
- `1` = manual RPM targets
- `2` = automatic (firmware-managed, default)

```bash
# Set manual mode
echo 1 | sudo tee /sys/devices/platform/hp-wmi/hwmon/hwmon*/pwm1_enable

# Set fan RPMs (check fan*_max for limits)
echo 5500 | sudo tee /sys/devices/platform/hp-wmi/hwmon/hwmon*/fan1_target
echo 5200 | sudo tee /sys/devices/platform/hp-wmi/hwmon/hwmon*/fan2_target

# Return to automatic
echo 2 | sudo tee /sys/devices/platform/hp-wmi/hwmon/hwmon*/pwm1_enable
```

#### Keyboard RGB (single-zone)
```bash
# Set color (R G B, 0–255 each)
echo "255 0 0" | sudo tee /sys/class/leds/hp::kbd_backlight/multi_intensity

# Set brightness (0–255)
echo 128 | sudo tee /sys/class/leds/hp::kbd_backlight/brightness
```

### Troubleshooting

If `insmod` fails with "Unknown symbol", load the dependencies first:
```bash
sudo modprobe platform_profile
sudo modprobe sparse-keymap
sudo modprobe led_class_multicolor
```

If `dmesg` shows "module verification failed" — this is expected for out-of-tree modules on Secure Boot systems; the module still loads but taints the kernel.

### Based on
- [TUXOV/hp-wmi-fan-and-backlight-control](https://github.com/TUXOV/hp-wmi-fan-and-backlight-control)
- GUI: [victus-control](https://github.com/Vilez0/victus-control)

### Disclaimer
USE AT YOUR OWN RISK. NO WARRANTY PROVIDED.


