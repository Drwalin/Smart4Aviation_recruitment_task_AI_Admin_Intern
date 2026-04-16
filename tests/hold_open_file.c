
#include <stdio.h>

int main(int argc, char **argv) {
	if (argc == 1) {
		printf("Please provide a valid file path to hold open as arguement.\n");
		return 1;
	}
	FILE *f = fopen(argv[1], "wb");
	if (f == NULL) {
		printf("Please provide a valid file path to hold open as arguement.\n");
		return 1;
	}
	
	fprintf(f, "Open\n");
	fflush(f);
	char c;
	scanf("%c", &c);
	fprintf(f, "Closed");
	fflush(f);
	fclose(f);
	return 0;
}
