#!/bin/bash

# Tested on Arch Linux x86_64 (Kernel: 6.19.11-arch1-1)
#
# Dependencies (tested version):
#   GNU coreutils (9.10)
#   GNU sed (4.9)
#   GNU tar (1.35)
#   GNU findutils (4.10.0-dirty)
#   GNU grep (3.12-modified)
#   GNU bash, (version 5.3.9(1)-release)

# Set constants variables for this call
time_offset_cutoff=$((3600*24*10))

# Set date 
current_time=$(date +%s)
destroy_cutoff_seconds=$((${current_time} - ${time_offset_cutoff} + 3600*24*11*0))
destroy_cutoff_date=$(date -u -d @${destroy_cutoff_seconds} +'%Y-%m-%d')

enable_verbose="0"
do_not_touch_open_logs="0"
remove_raw_logs="1"

Echo () {
	if [ "$enable_verbose" = "1" ]; then
		echo "$@"
	fi
}

IsFileAccessible () {
	if [ "$do_not_touch_open_logs" = "0" ]; then
		echo "1"
	else
		echo $(lsof -t "${1}" && "0" || "1")
	fi
}

Remove () {
	if [ "$(IsFileAccessible "${1}")" = "1" ]; then
		Echo "rm \"$1\""
		rm "$1"
	fi
}

GetNextFileName () {
	org="$1"
	number="$(echo "$org" | sed 's/^.*\.\([0-9]*\)$/\1/')"
	if [ "$number" = "" ]; then
		echo "${org}.1"
	elif [[ "$(echo "$number" | grep -e '^[0-9]*$')" = "" ]] ; then
		echo "${org}.1"
	else
		echo "$org" | sed $(echo 's/^\(.*\)\.\([0-9]*\)$/\1.$'"$((${number} + 1))"'/')
	fi
}

GetValidNewName () {
	name="$1"
	while true; do
		if test -f "$name"; then
			name="$(GetNextFileName "$name")"
		else
			echo "$name"
			return
		fi
	done
}

Move () {
	Echo "mv \"$1\" \"$2\""
	mv "$1" "$2"
}

Compress () {
	Echo "tar -czf \"$1\" \"${2}\""
	tar -czf "${1}" "${2}"
}

process_directory () {
	process_single_file () {
		src_file=$1
		file_path=$(dirname "$src_file")
		file_name=$(basename "$src_file")

		# Check if file is accessible (open in any process) and if we care about it).
		# If file is not accessible then skip it.
		if [ "$(IsFileAccessible "$src_file")" = "0" ]; then
			Echo "File \"${src_file}\" is open or inaccessible. Skipping."
			return
		fi

		if [[ $src_file != *.gz ]] ; then
			# File is not compressed.

			epoch_creation=$(stat -c %Y ${src_file})
			date_string=$(date -u -d @${epoch_creation} +'%Y-%m-%d')

			is_renamed_str=$(echo "${file_name}" | grep -e "\.[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}\.log")
			if [[ "${is_renamed_str}" = "" ]]; then
				# file is an original log file
				raw_renamed_name=$(echo "$file_name" | sed "s/^\(.*\).log\(.*\)/\1.${date_string}.log\2/")
				raw_renamed_name="${file_path}/$raw_renamed_name"
				raw_renamed_name="$(GetValidNewName "$raw_renamed_name")"

				Move "$src_file" "$raw_renamed_name"
				src_file="$raw_renamed_name"
				file_path=$(dirname "$src_file")
				file_name=$(basename "$src_file")
				
				echo Is not renamed: $file_name ":" "'${is_renamed_str}'"
			else
				echo Is renamed: $file_name
			fi

			if [[ "$date_string" < "$destroy_cutoff_date" ]] ; then
				if [[ "$remove_raw_logs" = "1" ]] ; then
					Rm "$src_file"
				fi
			else
				gz_file_name=$(echo "${src_file}.gz")
				if ! [[ -f "$gz_file_name" ]] ; then
					Compress "${gz_file_name}" "${src_file}"
				fi
			fi
		else
			# File is compressed, checinkg if it's old enough to remove
			creation_date=$(echo "$file_name" \
				| sed "s/^.*\.\([0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}\)\.log.*$/\1/")
			if [[ "$creation_date" < "$destroy_cutoff_date" ]] ; then
				Remove "$src_file"
			fi
		fi
	}

	# Check if an argument is a directory or a file. When it's a log file,
	# process it. If it's a directory, scan directory recursively for log files.
	directory=$1
	if ! [ -d "$directory" ]; then
		file="$directory"
		if [ -f "$file" ]; then
			if [[ "$file" =~ .*\.log.* ]]; then
				process_single_file "$file"
			else
				echo "'$file' is not a directory, neither a log file. Skipping."
			fi
		else
			echo "'$directory' is not a directory, neither a file. Skipping."
		fi
		return
	fi

	# Find files that need checking
	# files=$(find $directory -type f | grep .log.)
	files=$(find $directory -type f | grep .log)

	# iterate over each found file
	while IFS= read -r file; do
		if [[ ${#file} -ge 4 ]]; then
			process_single_file "${file}"
		fi
	done <<< "$files"
}

had_directories="0"

print_help () {
	echo "Usage: $0 [OPTION]... [DIRECTORIES]..."
	echo "  When no paths are given, using default: /opt/logs"
	echo ""
	echo "Program renames and compresses log files in supplied directories."
	echo "Program removes compressed log files at least 11 days old."
	echo "Program determines date of file by time of last data modification, rounded down to the begining of a day."
	echo "Program by default removes old log files with compressed files."
	echo "Program assumes that original log files do not have the following signature:"
	echo "  <name>.YYYY-MM-DD.log<remaing part of the name>"
	echo "  As such files are interpreded as already renamed."
	echo ""
	echo "Available options:"
	echo "  --verbose                 Enalbe printing all performed actions."
	echo "  --do-not-touch-open-logs  Disable modifying or copying files that are open by any process."
	echo "  --do-not-remove-logs      Disable removing renamed raw log files."
	echo "  --help                    Print this help message."
}

for var in "$@"
do
	if [ "$var" = "--verbose" ]; then
		enable_verbose="1"
	elif [ "$var" = "--do-not-touch-open-logs" ]; then
		do_not_touch_open_logs="1"
	elif [ "$var" = "--do-not-remove-logs" ]; then
		remove_raw_logs="0"
	elif [ "$var" = "--help" ]; then
		print_help
		exit
	fi
done

# Check for directories in arguments
#   Execute process_directory for each argument directory
#   If no arguments are present, call process_directory with: /opt/logs
for var in "$@"
do
	if [ "$var" = "--verbose" ]; then
		:
	elif [ "$var" = "--do-not-touch-open-logs" ]; then
		:
	elif [ "$var" = "--do-not-remove-logs" ]; then
		:
	else
		process_directory "$var"
		had_directories="1"
	fi
done

if [ "$had_directories" = "0" ]; then
	print_help
	exit
	process_directory "/opt/logs"
fi

