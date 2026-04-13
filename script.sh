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

process_directory () {
	process_single_file () {
		src_file=$1
		file_path=$(dirname "$src_file")
		file_name=$(basename "$src_file")

		if [[ $src_file != *.gz ]] ; then
			# Process raw log file:
			#   - remove if it's too old
			#   - compress if it's not too old
			epoch_creation=$(stat -c %W ${src_file})
			if [ "${epoch_creation}" = "0" ] ; then
				# Use timestamp of status change when creation date is not available
				epoch_creation=$(stat -c %Z ${src_file})
			fi
			date_string=$(date -u -d @${epoch_creation} +'%Y-%m-%d')

			# Compare creation date
			if ! [[ "$date_string" < "$destroy_cutoff_date" ]] ; then
				# Compress raw log file if it's not too old
				gz_file_name=$(echo "$file_name" | sed "s/^\(.*\).log\(.*\)/\1.${date_string}.log\2.gz/")
				# 			echo "${file_name}" "->" "${gz_file_name}"
				echo "tar -czf \"${file_path}/${gz_file_name}\" \"${src_file}\""
				tar -czf "${file_path}/${gz_file_name}" "${src_file}"
			else
				echo "rm \"$src_file\""
			fi
			# Remove old raw log file.
			rm "$src_file"
		else
			creation_date=$(echo "$file_name" \
				| sed "s/^.*\.\([0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}\)\.log.*$/\1/")
			echo "Compare: " "\"$creation_date\"" "<" "\"$destroy_cutoff_date\""
			if [[ "$creation_date" < "$destroy_cutoff_date" ]] ; then
				echo "rm \"$src_file\""
				rm "$src_file"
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
				echo "process as file '$file'"
				process_single_file "$file"
			else
				echo "'$file' is not a directory, neither a file. Skipping."
			fi
		else
			echo "'$directory' is not a directory, neither a file. Skipping."
		fi
		return
	fi
	echo "process as directory '$directory'"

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

# Check for directories in arguments
#   Execute process_directory for each argument directory
#   If no arguments are present, call process_directory with: /opt/logs
if (( $# == 0 )) ; then
	echo "Usage: $0 [DIRECTORIES]..."
	echo "  When no paths are given, using default: /opt/logs"
	exit
	process_directory "/opt/logs"
	exit
else
	for var in "$@"
	do
		process_directory "$var"
	done
	exit
fi

