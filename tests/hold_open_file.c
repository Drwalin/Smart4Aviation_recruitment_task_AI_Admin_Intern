
#include <stdio.h>

int main(int artgc, char **argv) {
	FILE *f = fopen(argv[1], "wb");
	fprintf(f, "Open\n");
	fflush(f);
	char c;
	scanf("%c", &c);
	fprintf(f, "Closed");
	fflush(f);
	fclose(f);
	return 0;
}
