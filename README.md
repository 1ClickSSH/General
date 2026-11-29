# 1ClickSSH

Set up OpenSSH on a Windows x64 or Windows PE (WinPE) x64 virtual machine running in VMware, then connect to it over SSH.

## Quick start

1. **Download the installer.** [Download 1ClickSSH.zip](https://github.com/1ClickSSH/General/releases/download/v5/1ClickSSH.zip) and extract it, or clone the repository.

   ```sh
   git clone https://github.com/1ClickSSH/General.git
   ```

2. **Set up your SSH key.** On the computer you will connect from, open a terminal with OpenSSH installed. If you need an Ed25519 key pair, run this command.

   ```sh
   ssh-keygen -t ed25519 -f 1clickssh-key
   ```

   Replace the contents of `audit_ed25519.pub` in your copy of the installer with the contents of `1clickssh-key.pub`. Keep `1clickssh-key`, the private key, on the computer you will connect from. If you already have an Ed25519 key pair, use its public-key file here and its private-key path in step 5.

3. **Set the Windows host ID.** If the computer running VMware uses Windows, run this command in Command Prompt on that computer.

   ```bat
   reg query "HKLM\SOFTWARE\Microsoft\Cryptography" /v MachineGuid
   ```

   In your local copy of `host-machine-id.txt`, replace the existing line with just the GUID value. The installer uses this value to avoid running on your VMware host. Keep the edited file in your local installer folder.

4. **Install SSH inside the virtual machine.** Copy the entire installer folder into the running virtual machine (VM). In WinPE, you can use the `X:` drive. Open Command Prompt as administrator inside the VM. On Windows, use a local administrator account. Go to the copied folder and run this command.

   ```bat
   INSTALL-SSH.cmd
   ```

5. **Connect from your computer.** When the installer shows `SSH READY`, use the name next to `USER` and the IPv4 address shown for the VM's network adapter. Run the command below from the folder where you saved `1clickssh-key`. Replace `username` and `vm-ip-address` with the values from your VM.

   ```sh
   ssh -i 1clickssh-key -p 2222 username@vm-ip-address
   ```

   The first time you connect, compare the fingerprint shown by your SSH client with the fingerprint under `HOST KEY` in the installer output. Accept the connection if they match.

## Windows and WinPE

- **Windows** uses the local account that ran the installer. Use `START-SSH.cmd` inside the VM to start SSH again after a reboot.
- **WinPE** creates the temporary administrator account `vmpeaudit`. It stores the SSH setup in RAM on `X:`. Rebooting clears the setup and host key. The WinPE image must support local accounts and include `sc.exe`, `net.exe`, `icacls.exe`, and `findstr.exe`.

Run `STOP-SSH.cmd` as administrator inside the VM to stop and disable SSH. Run `START-SSH.cmd` as administrator to enable it and start it again.

## Troubleshooting

- **No `SSH READY` message.** Confirm that you are in a VMware VM and running Command Prompt as administrator. If setup failed, open `%TEMP%\1ClickSSH-install.log` and, if present, `%TEMP%\1ClickSSH-sshd.log` inside the VM.
- **Connection times out.** Check the VM's IPv4 address and confirm that its firewall allows inbound TCP port `2222`. SSH accepts connections from IPv4 addresses that can reach the VM. If you connect from outside VMware's NAT network, you may need to forward TCP port `2222` to the VM.
- **`Permission denied (publickey)`.** Use the username next to `USER` in the installer output. Check that the private key passed to `ssh -i` matches the public key in `audit_ed25519.pub` when you ran the installer.

See [INSTRUCTIONS.txt](INSTRUCTIONS.txt) for the plain-text guide.
