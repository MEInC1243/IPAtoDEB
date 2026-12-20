# IPAtoDEB
Little .sh script to convert .ipa to .deb (jailbreak formatted) file.

Usage:
1. Convert your application using script
2. Transfer it using USB or SSH (scp mobile@YOUR-DEVICE-IP)
3. Connect to device using ssh (ssh mobile@YOUR-DEVICE-IP)
4. (On target device) sudo dpkg -i YOUR-APPLICATION.deb
5. (On target device) uicache -f
6. (On target device) respring or reload userspace (in case AppleTV)
