#!/bin/bash

echo "* Fuzzy Clock staring $(date)"

export PATH="$HOME/.rbenv/bin:$PATH"
eval "$(rbenv init -)"

cd ~/tidbyt-apps

git pull

echo "Updating data"
ruby src/fuzzy_clock_data.rb

bin/push src/fuzzy_clock_data.star

echo "* Fuzzy Clock done $(date)"
echo ""
