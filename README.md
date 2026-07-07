# blobsip
A simple tool for dumping and converting iOS device **onboard SHSH blobs** using tihmstar's img4tool.

## Description
blobsip simplifies the process of extracting onboard SHSH blobs from iOS devices via SSH and converting them to the standard .shsh format.

## Features
- **Easy Installation**: Automated setup of img4tool and all its dependencies
- **Homebrew Management**: Automatically installs Homebrew if not present
- **Onboard SSH Dumping**: Direct extraction of onboard SHSH blobs from iOS devices via SSH
- **File Conversion**: Convert .raw files to .shsh format
- **Selective Uninstall**: Clean removal of installed dependencies

## Prerequisites
- macOS
- Jailbroken device with:
  - OpenSSH installed
  - Root password set (default is `alpine`)
  - Connected to the same network
- Internet connection (for dependency installation)

## Installation
### Option 1: Git Clone (Recommended)
```bash
git clone https://github.com/glaurossi/blobsip
cd blobsip
chmod +x blobsip.sh
./blobsip.sh
```
### Option 2: Manual Download
1. Download the ZIP file from this repository
2. Extract the contents
3. Open Terminal and navigate to the extracted folder
4. Make the script executable: `chmod +x blobsip.sh`
5. Run the script: `./blobsip.sh`

## Usage
Run the script and follow the on-screen menu:
1. **Setup Environment**: Installs all required tools and libraries.
2. **Dump Onboard Blobs**: Dumps blobs from your iOS device and converts them to `.shsh` format.
3. **Convert Dumps**: Converts an existing `.raw` file to `.shsh` format.
4. **Uninstall**: Selectively uninstalls dependencies and tools installed by this script.
5. **Exit**: Quits the script. duh

## Dependencies
This tool relies on:
- [tihmstar/img4tool](https://github.com/tihmstar/img4tool) - Core blob manipulation tool
- [tihmstar/libgeneral](https://github.com/tihmstar/libgeneral) - General utility library (required by img4tool)
- Homebrew packages: [autoconf](https://formulae.brew.sh/formula/autoconf), [automake](https://formulae.brew.sh/formula/automake), [libtool](https://formulae.brew.sh/formula/libtool), [pkg-config](https://formulae.brew.sh/formula/pkgconf), [openssl](https://formulae.brew.sh/formula/openssl@3), [libplist](https://formulae.brew.sh/formula/libplist), [sshpass](https://formulae.brew.sh/formula/sshpass)

## Credits
This project is inspired by and built upon:
- **[tihmstar/img4tool](https://github.com/tihmstar/img4tool)** - The core SHSH blob manipulation tool
- **[tihmstar/libgeneral](https://github.com/tihmstar/libgeneral)** - General utility library providing debugging and logging capabilities
- **[MatthewPierson/deverser](https://github.com/MatthewPierson/deverser)** - Inspiration for the dumping method

## Disclaimer
This tool is for educational and research purposes only.

## License
This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.