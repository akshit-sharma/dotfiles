# ~/.bashrc.d/010_path.sh
# PATH additions for local binaries and development toolchains

LOCAL_BIN="$HOME/.local/bin"

if [[ ":$PATH:" != *":$LOCAL_BIN:"* ]]; then
    export PATH="$LOCAL_BIN:$PATH"
fi

if [[ -d "$NRF_HOME/bin" && ":$PATH:" != *":$NRF_HOME/bin:"* ]]; then
    export PATH="$NRF_HOME/bin:$PATH"
fi
