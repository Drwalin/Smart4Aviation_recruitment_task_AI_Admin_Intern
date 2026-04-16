# LogFiles Manager

Script that compresses log files.
For more information use:
```
./manage_logs.sh --help
```

## Default execution

When `manage_logs.sh` is executed without any arguemnts it prints help message
and executes it's procedures on `/opt/logs` directory.

Program by default does not move/remove open files, but it removes original log
files after compression to change this behavior see `--help`.

## Simple Testing

First prepare test files by running:
```
./tests/create_test_files.sh
```

Optionally, compile `tests/hold_open_file.c` with gcc or other C compiler and
run it in another terminal session. This program holds opens a file given in
argument and 

Then you can run file to test on test `logs` directory:
```
./manage_logs.sh --verbose ./logs
```

