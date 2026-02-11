#!/bin/bash

# --- Configuration ---
INPUT_FILE="/Volumes/xxxx/file.xml"
OUTPUT_FILE="/Volumes/xxxx/file.xml"
DICT_FILE="translation_dict.txt"

# 1. Validation
if [ ! -f "$INPUT_FILE" ]; then
    echo "Error: $INPUT_FILE not found."
    exit 1
fi

# Clear previous dictionary
rm -f "$DICT_FILE"
touch "$DICT_FILE"

echo "Step 1: Extracting text..."
# Extract unique text from: title, desc, category, display-name
items=$(perl -ne 'print "$2\n" while /<(title|desc|category|display-name)[^>]*>(.*?)<\/\1>/g' "$INPUT_FILE" | sort -u)

if [ -z "$items" ]; then
    echo "Error: No text found to translate."
    exit 1
fi

echo "Step 2: Translating and Sanitizing..."

# Loop through items and build the dictionary file
count=0
while read -r line; do
    if [ -n "$line" ]; then
        # Translate
        translated=$(trans -b -s ja -t en "$line")

        if [ -n "$translated" ]; then
            
            # --- THE FIX: ESCAPE XML CHARACTERS ---
            # We must convert & to &amp;, " to &quot;, etc.
            # We use sed to handle these replacements on the translated string
            safe_trans=$(echo "$translated" | sed 's/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g; s/"/\&quot;/g; s/'"'"'/\&apos;/g')

            ((count++))
            echo " [$count] $line -> $safe_trans"
            
            # Save to dictionary file
            echo "${line}|||${safe_trans}" >> "$DICT_FILE"
        fi
    fi
done <<< "$items"

echo "Step 3: Applying dictionary to XML..."

# 3. Apply the Dictionary
perl -e '
use strict;
use warnings;
use utf8;
binmode(STDIN, ":utf8");
binmode(STDOUT, ":utf8");

# 1. Load Dictionary
my %dict;
open(my $fh, "<:utf8", $ARGV[0]) or die "Cannot open dictionary: $!";
while(<$fh>) {
    chomp;
    my ($src, $tgt) = split(/\|\|\|/, $_);
    if ($src && $tgt) {
        $dict{$src} = $tgt;
    }
}
close($fh);

# 2. Process XML File
open(my $xml, "<:utf8", $ARGV[1]) or die "Cannot open XML: $!";
while(<$xml>) {
    my $line = $_;
    
    # Check if line contains any of our Japanese keys
    if ($line =~ /^(.*>)(.*)(<.*)$/) {
        my $content = $2;
        if (exists $dict{$content}) {
            # Replace content with our sanitized translation
            $line = $1 . $dict{$content} . $3 . "\n";
            
            # Fix language tags
            $line =~ s/lang="ja"/lang="en"/;
            $line =~ s/lang="ja_JP"/lang="en"/;
        }
    }
    print $line;
}
close($xml);
' "$DICT_FILE" "$INPUT_FILE" > "$OUTPUT_FILE"

# Cleanup
rm "$DICT_FILE"

if [ -s "$OUTPUT_FILE" ]; then
    echo "------------------------------------------------"
    echo "Success! XML Error fixed. File created: $OUTPUT_FILE"
else
    echo "ERROR: Output file is empty."
fi

echo "Launch Emby EPG refresh"
cd /xxxxxx/xxxxx/xxxxx/xxxx/ 
  ./emby_trigger_epg.sh