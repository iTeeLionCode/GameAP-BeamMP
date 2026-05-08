#!/bin/bash

get_file() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        if [ "$ID" = "debian" ] && [ "$VERSION_ID" = "12" ]; then
            echo "BeamMP-Server.debian.12.x86_64"
        elif [ "$ID" = "debian" ] && [ "$VERSION_ID" = "13" ]; then
            echo "BeamMP-Server.debian.13.x86_64"
        elif [ "$ID" = "ubuntu" ] && [ "$VERSION_ID" = "22.04" ]; then
            echo "BeamMP-Server.ubuntu.22.04.x86_64"
        elif [ "$ID" = "ubuntu" ] && [ "$VERSION_ID" = "24.04" ]; then
            echo "BeamMP-Server.ubuntu.24.04.x86_64"
        else
            echo ""
        fi
    else
        echo ""
    fi
}

get_remote_sha() {
    local file="$1"
    curl -sL "https://api.github.com/repos/BeamMP/BeamMP-Server/releases/latest" | \
    awk -v f="$file" '
    $0 ~ "\"name\": \"" f "\"" {found=1} 
    found && /"digest"/ {gsub(/.*"digest": "sha256:|",/, ""); print; exit}
    '
}

get_local_sha() {
    if [ -f "$1" ]; then
        sha256sum "$1" | cut -d' ' -f1
    else
        echo ""
    fi
}

download() {
    echo "Downloading..."
    curl -L -o "$1" "https://github.com/BeamMP/BeamMP-Server/releases/latest/download/${2}"
    chmod +x "$1"
    echo "Done"
}

check_if_update_needed() {
    local output="$1"
    local file="$2"
    
    echo "File: $file"
    echo "Getting remote SHA256..."
    REMOTE_SHA=$(get_remote_sha "$file")
    
    if [ -z "$REMOTE_SHA" ]; then
        echo "Failed to get remote SHA256, downloading anyway..."
        download "$output" "$file"
        return 1
    fi
    
    LOCAL_SHA=$(get_local_sha "$output")
    
    if [ "$LOCAL_SHA" = "$REMOTE_SHA" ] && [ -n "$LOCAL_SHA" ]; then
        echo "Up to date (SHA256: $LOCAL_SHA)"
        return 1
    fi
    
    if [ -n "$LOCAL_SHA" ]; then
        echo "Update available: $LOCAL_SHA -> $REMOTE_SHA"
    else
        echo "No local file, downloading..."
    fi
    
    return 0
}

OUTPUT="server"
FILE=$(get_file)

if [ -z "$FILE" ]; then
    echo "Unsupported OS"
    exit 1
fi

check_if_update_needed "$OUTPUT" "$FILE"
if [ $? -eq 0 ]; then
    download "$OUTPUT" "$FILE"
fi

chmod +x ./server

./server
