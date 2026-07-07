#!/bin/bash

# exit on error
set -e
set -o pipefail

# define paths
SRC_DIR="$HOME"
BIN_DIR="/usr/local/bin"

# define colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# install homebrew if missing
install_homebrew() {
    if ! command -v brew &>/dev/null; then
        echo -e "${YELLOW}Homebrew not found. Installing Homebrew..${NC}"
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        # add homebrew to path based on shell
        if [[ "$SHELL" == */zsh ]]; then
            echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >>~/.zshrc
            eval "$(/opt/homebrew/bin/brew shellenv)"
        elif [[ "$SHELL" == */bash ]]; then
            echo 'eval "$(/usr/local/bin/brew shellenv)"' >>~/.bashrc
            eval "$(/usr/local/bin/brew shellenv)"
        fi
    fi
}

# install missing dependencies
install_missing_deps() {
    local deps=("$@")
    local missing=()
    for dep in "${deps[@]}"; do
        if ! brew list "$dep" &>/dev/null; then
            missing+=("$dep")
        fi
    done
    if [ ${#missing[@]} -gt 0 ]; then
        for dep in "${missing[@]}"; do
            echo -e "${BLUE}Installing ${CYAN}$dep${NC}.."
            brew install "$dep" &>/dev/null
            echo -e "${GREEN}✓ ${CYAN}$dep${NC} installed"
        done
    else
        echo -e "${GREEN}All dependencies already installed.${NC}"
    fi
}

# install tihmstar's libgeneral and img4tool
install_tools() {
    # libgeneral
    if [ ! -f "/usr/local/lib/libgeneral.a" ] && [ ! -f "/usr/local/lib/libgeneral.dylib" ] && \
       [ ! -f "/opt/homebrew/lib/libgeneral.a" ] && [ ! -f "/opt/homebrew/lib/libgeneral.dylib" ]; then
        if [ ! -d "$SRC_DIR/libgeneral" ]; then
            echo -e "${BLUE}Installing tihmstar's libgeneral..${NC}"
            git clone https://github.com/tihmstar/libgeneral.git "$SRC_DIR/libgeneral"
        fi
        echo -e "${BLUE}Building libgeneral..${NC}"
        cd "$SRC_DIR/libgeneral"
        ./autogen.sh &>/dev/null
        make &>/dev/null
        sudo make install &>/dev/null
        cd - >/dev/null
        echo -e "${GREEN}✓ libgeneral installed"
    fi

    # img4tool
    if ! command -v img4tool &>/dev/null; then
        if [ ! -d "$SRC_DIR/img4tool" ]; then
            echo -e "${BLUE}Installing img4tool..${NC}"
            git clone https://github.com/tihmstar/img4tool.git "$SRC_DIR/img4tool"
        fi
        echo -e "${BLUE}Building img4tool..${NC}"
        cd "$SRC_DIR/img4tool"
        ./autogen.sh &>/dev/null
        make &>/dev/null
        sudo make install &>/dev/null
        cd - >/dev/null
        echo -e "${GREEN}✓ img4tool installed"
    fi
}

# convert .raw to .shsh
convert_raw() {
    local raw_path
    
    # ask for path
    if [ $# -eq 0 ]; then
        read -p "Enter the path to the .raw file: " raw_path
    else
        raw_path="$1"
    fi
    
    if [ -f "$raw_path" ]; then
        raw_dir=$(dirname "$raw_path")
        raw_file=$(basename "$raw_path")
        shsh_file="${raw_file%.raw}.shsh"
        echo -e "${BLUE}Converting ${CYAN}$raw_file${NC} to .shsh in ${CYAN}$raw_dir${NC}.."
        
        if img4tool --convert -s "$raw_dir/$shsh_file" "$raw_path" &>/dev/null; then
            echo -e "${GREEN}Conversion complete!${NC}"
            
            # extract ecid and rename file
            if ecid=$(img4tool -s "$raw_dir/$shsh_file" 2>/dev/null | grep "ECID" | sed 's/.*ECID: //'); then
                mv "$raw_dir/$shsh_file" "$raw_dir/${ecid}.shsh"
                echo -e "${GREEN}Check for ${CYAN}${ecid}.shsh${NC}"
                
                # display generator
                if generator=$(cat "$raw_dir/${ecid}.shsh" | grep "<string>0x" | cut -c10-27); then
                    echo -e "${GREEN}Generator: ${CYAN}$generator${NC}"
                fi
            else
                echo -e "${YELLOW}Could not extract ECID, keeping as ${CYAN}$shsh_file${NC}"
            fi
        else
            echo -e "${RED}Conversion failed${NC}"
            return 1
        fi
    else
        echo -e "${RED}Error: ${CYAN}$raw_path${NC} not found.${NC}"
        return 1
    fi
}

# dump .raw from idevice and optionally convert to .shsh
dump_and_convert() {
    while true; do
        echo -e "${PURPLE}=== Device Dump Instructions ===${NC}"
        echo -e "${YELLOW}Before proceeding, ensure:${NC}"
        echo -e "${CYAN}• OpenSSH is installed on your device${NC}"
        echo -e "${CYAN}• You know your device's IP address (found in WiFi settings)${NC}"
        echo -e "${CYAN}• Default root password is 'alpine' (unless changed)${NC}"
        echo ""
        echo -e "${BLUE}OpenSSH installation:${NC} https://cydia.saurik.com/openssh.html"
        echo ""
        
        read -p "Enter your device's IP address: " ip
        read -s -p "Enter device root password (default: alpine): " password
        echo ""
        clear
        echo -e "${BLUE}Connecting to device at ${CYAN}$ip${NC}.."
        
        # test ssh connection
        if sshpass -p "$password" ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o PreferredAuthentications=password -o PubkeyAuthentication=no root@"$ip" "true" &>/dev/null; then
            echo -e "${GREEN}Connection successful!${NC}"
            break
        else
            clear
            echo -e "${RED}Connection failed. Please check:${NC}"
            echo -e "${CYAN}• IP address is correct${NC}"
            echo -e "${CYAN}• OpenSSH is installed and running${NC}"
            echo -e "${CYAN}• Device is on the same network${NC}"
            echo -e "${CYAN}• Password is correct${NC}"
            read -p "Press enter to try again.."
            clear
            continue
        fi
    done
    
    read -p "Dump file? (y/n): " dump_choice
    if [[ "$dump_choice" =~ ^[Yy]$ ]]; then
        clear
        echo -e "${BLUE}Dumping onboard SHSH to device..${NC}"
        
        script_dir=$(dirname "$0")
        if sshpass -p "$password" ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o PreferredAuthentications=password -o PubkeyAuthentication=no root@"$ip" << 'EOF'
            cat /dev/rdisk1 | dd of=dump.raw bs=256 count=$((0x4000))
            if [ $? -eq 0 ]; then
                echo "DUMP_SUCCESS"
            else
                echo "DUMP_FAILED"
                exit 1
            fi
EOF
        then
            echo -e "${GREEN}Dump completed on device${NC}"
            
            echo -e "${BLUE}Copying dump.raw to local machine..${NC}"
            
            # copy file to script directory
            if sshpass -p "$password" scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o PreferredAuthentications=password -o PubkeyAuthentication=no root@"$ip":dump.raw "$script_dir/dump.raw" &>/dev/null; then
                echo -e "${GREEN}dump.raw copied successfully!${NC}"
            else
                # fallback: copy to home then move to script directory
                echo -e "${YELLOW}Direct copy failed, trying fallback method..${NC}"
                if sshpass -p "$password" scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o PreferredAuthentications=password -o PubkeyAuthentication=no root@"$ip":dump.raw dump.raw &>/dev/null; then
                    mv dump.raw "$script_dir/dump.raw"
                    echo -e "${GREEN}dump.raw copied successfully!${NC}"
                else
                    echo -e "${RED}Failed to copy dump.raw from device${NC}"
                    return 1
                fi
            fi
            
            # check if file exists locally
            if [ -f "$script_dir/dump.raw" ]; then
                read -p "Would you like to convert to .shsh now? (y/n): " convert_choice
                if [[ "$convert_choice" =~ ^[Yy]$ ]]; then
                    if convert_raw "$script_dir/dump.raw"; then
                        echo -e "${GREEN}Dump and conversion completed successfully!${NC}"
                    else
                        echo -e "${RED}Conversion failed${NC}"
                        return 1
                    fi
                fi
            else
                echo -e "${RED}dump.raw not found locally after copy${NC}"
                return 1
            fi
        else
            echo -e "${RED}Failed to dump file on device${NC}"
            return 1
        fi
    fi
}

# uninstall dependencies (selective)
uninstall_selective() {
    local deps=("autoconf" "automake" "libtool" "pkg-config" "openssl" "libplist" "sshpass" "libgeneral" "img4tool")
    local selections=()
    local cursor=0
    local i

    # selections array with unchecked boxes
    for i in "${!deps[@]}"; do
        selections[$i]=" "
    done

    tput civis

    trap 'tput cnorm; exit' INT

    while true; do
        clear
        echo -e "${PURPLE}=== Uninstall Selective Menu ===${NC}"
        echo "Use arrow keys to navigate and space to select/unselect"
        echo ""

        for i in "${!deps[@]}"; do
            local checkbox="[${selections[$i]}]"
            local line="${deps[$i]}"
            if [[ $cursor -eq $i ]]; then
                echo -e " ${YELLOW}>${NC} $checkbox $line"
            else
                echo "   $checkbox $line"
            fi
        done

        echo ""

        local apply_label="Uninstall selected items"
        local quit_label="Quit to main menu"

        if [[ $cursor -eq ${#deps[@]} ]]; then
            echo -e " ${YELLOW}>${NC} $apply_label"
        else
            echo "   $apply_label"
        fi

        if [[ $cursor -eq $((${#deps[@]} + 1)) ]]; then
            echo -e " ${YELLOW}>${NC} $quit_label"
        else
            echo "   $quit_label"
        fi

        IFS= read -s -n 1 key
        if [[ "$key" == $'\x1b' ]]; then
            read -s -n 2 rest
            if [[ "$rest" == "[A" ]]; then # up arrow key
                cursor=$(((cursor - 1 + ${#deps[@]} + 2) % (${#deps[@]} + 2)))
            elif [[ "$rest" == "[B" ]]; then # down arrow key
                cursor=$(((cursor + 1) % (${#deps[@]} + 2)))
            fi
        elif [[ "$key" == " " ]]; then
            # space key toggles selection
            if [[ $cursor -lt ${#deps[@]} ]]; then
                if [[ "${selections[$cursor]}" == " " ]]; then
                    selections[$cursor]="x"
                else
                    selections[$cursor]=" "
                fi
            fi
        elif [[ "$key" == "" ]]; then
            # enter key processes selection
            if [[ $cursor -lt ${#deps[@]} ]]; then
                # toggle item selection
                if [[ "${selections[$cursor]}" == " " ]]; then
                    selections[$cursor]="x"
                else
                    selections[$cursor]=" "
                fi
            elif [[ $cursor -eq ${#deps[@]} ]]; then
                # apply uninstall for selected items
                tput cnorm

                local selected=()
                for i in "${!selections[@]}"; do
                    if [[ "${selections[$i]}" == "x" ]]; then
                        selected+=("${deps[$i]}")
                    fi
                done

                if [ ${#selected[@]} -eq 0 ]; then
                    echo -e "${YELLOW}No items selected to uninstall.${NC}"
                    sleep 2
                else
                    for item in "${selected[@]}"; do
                        case "$item" in
                        autoconf | automake | libtool | pkg-config | openssl | libplist | sshpass)
                            clear
                            echo -e "${BLUE}Uninstalling ${CYAN}$item${NC}.."
                            brew uninstall "$item" &>/dev/null || true
                            echo -e "${GREEN}✓ ${CYAN}$item${NC} uninstalled"
                            ;;
                        libgeneral)
                            echo -e "${BLUE}Uninstalling ${CYAN}libgeneral${NC}.."
                            if [ -d "$SRC_DIR/libgeneral" ]; then
                                cd "$SRC_DIR/libgeneral"
                                sudo make uninstall &>/dev/null || true
                                cd - >/dev/null
                                rm -rf "$SRC_DIR/libgeneral"
                            fi
                            # manually remove libgeneral leftovers
                            sudo rm -f /usr/local/lib/libgeneral.* 2>/dev/null || true
                            sudo rm -rf /usr/local/include/libgeneral 2>/dev/null || true
                            echo -e "${GREEN}✓ ${CYAN}libgeneral${NC} uninstalled"
                            ;;
                        img4tool)
                            echo -e "${BLUE}Uninstalling ${CYAN}img4tool${NC}.."
                            if [ -d "$SRC_DIR/img4tool" ]; then
                                cd "$SRC_DIR/img4tool"
                                sudo make uninstall &>/dev/null || true
                                cd - >/dev/null
                                rm -rf "$SRC_DIR/img4tool"
                            fi
                            # manually remove img4tool leftovers
                            sudo rm -rf /usr/local/include/img4tool 2>/dev/null || true
                            echo -e "${GREEN}✓ ${CYAN}img4tool${NC} uninstalled"
                            ;;
                        esac
                    done
                    echo ""
                    echo -e "${GREEN}Uninstall complete.${NC}"
                    sleep 2
                fi
                break
            elif [[ $cursor -eq $((${#deps[@]} + 1)) ]]; then
                tput cnorm
                return 2
                break
            fi
        fi
    done

    tput cnorm
    trap - INT
}

# main menu
while true; do
    clear
    echo -e "${CYAN}=== blobsip Menu ===${NC}"
    echo -e "${NC}1. Setup Environment"
    echo -e "${NC}2. Dump Onboard Blobs"
    echo -e "${NC}3. Convert Dumps"
    echo -e "${NC}4. Uninstall"
    echo -e "${NC}5. Exit"
    echo ""
    read -p "Choose an option (1-5): " choice

    case $choice in
    1)
        clear
        echo -e "${PURPLE}Checking dependencies..${NC}"
        brew_deps=("autoconf" "automake" "libtool" "pkg-config" "openssl" "libplist" "sshpass")
        
        # check brew dependencies and store results
        echo -e "${BLUE}Homebrew packages:${NC}"
        brew_missing=()
        for dep in "${brew_deps[@]}"; do
            if brew list "$dep" &>/dev/null; then
                echo -e "${GREEN}${NC} $dep: ${GREEN}Installed${NC}"
            else
                echo -e "${RED}${NC} $dep: ${RED}Not installed${NC}"
                brew_missing+=("$dep")
            fi
        done
        echo ""
        
        # check compiled tools and store results
        echo -e "${BLUE}Compiled tools:${NC}"
        tools_missing=()
        
        # img4tool
        if command -v img4tool &>/dev/null; then
            echo -e "${GREEN}${NC} img4tool: ${GREEN}Installed${NC}"
        else
            echo -e "${RED}${NC} img4tool: ${RED}Not installed${NC}"
            tools_missing+=("img4tool")
        fi
        
        # libgeneral
        if [ -f "/usr/local/lib/libgeneral.a" ] || [ -f "/usr/local/lib/libgeneral.dylib" ] || \
           [ -f "/opt/homebrew/lib/libgeneral.a" ] || [ -f "/opt/homebrew/lib/libgeneral.dylib" ]; then
            echo -e "${GREEN}${NC} libgeneral: ${GREEN}Installed${NC}"
        else
            echo -e "${RED}${NC} libgeneral: ${RED}Not installed${NC}"
            tools_missing+=("libgeneral")
        fi
        
        echo ""
        
        # install missing dependencies using stored results
        if [ ${#brew_missing[@]} -gt 0 ] || [ ${#tools_missing[@]} -gt 0 ]; then
            echo -e "${YELLOW}Some dependencies are missing.${NC}"
            read -p "Would you like to install them now? (y/n): " install_choice
            if [[ "$install_choice" =~ ^[Yy]$ ]]; then
                install_homebrew
                install_missing_deps "${brew_missing[@]}"
                install_tools
                echo -e "${GREEN}Installation complete!${NC}"
            fi
        else
            echo -e "${GREEN}Everything is set.${NC}"
        fi

        read -p "Press enter to continue.."
        ;;
    2)
        clear
        echo -e "${BLUE}Starting dump and conversion..${NC}"
        dump_and_convert || true
        read -p "Press enter to continue.."
        ;;
    3)
        clear
        echo -e "${BLUE}Starting conversion..${NC}"
        convert_raw || true
        read -p "Press enter to continue.."
        ;;
    4)
        clear
        echo -e "${YELLOW}Starting selective uninstallation..${NC}"
        rc=0
        uninstall_selective || rc=$?
        if [ "$rc" -ne 2 ]; then
            read -p "Press enter to continue.."
        fi
        ;;
    5)
        echo -e "${RED}Exiting..${NC}"
        exit 0
        ;;
    *)
        echo -e "${RED}Invalid option. Please choose 1-5.${NC}"
        read -p "Press enter to continue.."
        ;;
    esac
done
