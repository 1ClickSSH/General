# 1ClickSSH

Set up OpenSSH on a computer running Windows x64 or Windows PE (WinPE) x64, then connect to it over SSH.

## Quick start

1. **Download the installer.** [Download 1ClickSSH.zip](https://github.com/1ClickSSH/General/releases/download/v5/1ClickSSH.zip) and extract it, or clone the repository.

   ```sh
   git clone https://github.com/1ClickSSH/General.git
   ```

2. **Set up your SSH key.** On the computer you will connect from, open a terminal with OpenSSH installed. If you need an Ed25519 key pair, run this command.

   ```sh
   ssh-keygen -t ed25519 -f 1clickssh-key
   ```

   The installer comes with a placeholder. Replace the contents of `audit_ed25519.pub` in your copy of the installer with the contents of `1clickssh-key.pub`. Keep `1clickssh-key`, the private key, on the computer you will connect from. If you already have an Ed25519 key pair, use its public-key file here and its private-key path in step 4.

3. **Install SSH on the computer you want to access.** Copy the entire installer folder to that computer. In WinPE, you can use the `X:` drive. Open Command Prompt as administrator there. On Windows, use a local administrator account. Go to the copied folder and run this command.

   ```bat
   INSTALL-SSH.cmd
   ```

4. **Connect over SSH.** When the installer shows `SSH READY`, note the name next to `USER` and the IPv4 address of the network adapter you will connect to. Run the command below on the computer where you saved `1clickssh-key`. Replace `username` and `ip-address` with the values from the installer. Run it from the folder where you saved the key, or give the full path after `-i`.

   ```sh
   ssh -i 1clickssh-key -p 2222 username@ip-address
   ```

   The first time you connect, compare the fingerprint shown by your SSH client with the fingerprint under `HOST KEY` in the installer output. Accept the connection if they match.

## Windows and WinPE

- **Windows** uses the local account that ran the installer. Use `START-SSH.cmd` on the computer where you installed SSH to start it again after a reboot.
- **WinPE** creates the temporary administrator account `vmpeaudit`. It stores the SSH setup in RAM on `X:`. Rebooting clears the setup and host key. The WinPE image must support local accounts and include `sc.exe`, `net.exe`, `icacls.exe`, and `findstr.exe`.

On the computer where you installed SSH, run `STOP-SSH.cmd` as administrator to stop and disable SSH. It returns an error if it cannot confirm that SSH stopped. Run `START-SSH.cmd` as administrator to enable it and start it again.

## Troubleshooting

- **No `SSH READY` message.** Open Command Prompt as administrator and run the installer again. If setup failed, open `%TEMP%\1ClickSSH-install.log` and, if present, `%TEMP%\1ClickSSH-sshd.log` on the computer where you ran the installer. If an `sshd` service is already installed, the installer leaves that service alone.
- **Host key permission error.** If `%TEMP%\1ClickSSH-sshd.log` shows `bad permissions` for `ssh_host_ed25519_key`, SSH stopped because the server's private key was not protected. Use the latest release ZIP, add your public key, and run `INSTALL-SSH.cmd` as administrator. The installer grants access to the host key only to `SYSTEM` and `Administrators`.
- **Connection times out.** Check the computer's IPv4 address and confirm that its firewall allows inbound TCP port `2222`. SSH accepts connections from IPv4 addresses that can reach that computer. If the computer is behind NAT, connecting from outside its network may require forwarding TCP port `2222`.
- **`Permission denied (publickey)`.** Use the username next to `USER` in the installer output. Check that the private key passed to `ssh -i` matches the public key in `audit_ed25519.pub` when you ran the installer.

See [INSTRUCTIONS.txt](INSTRUCTIONS.txt) for the plain-text guide.
