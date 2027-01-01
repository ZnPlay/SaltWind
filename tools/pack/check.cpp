// Exercise the same resource decoder the native players use, on every export.
#include "filters.h"
#include <cstdio>
#include <vector>

int main() {
	uint32_t header[2];
	while (std::fread(header, 1, sizeof(header), stdin) == sizeof(header)) {
		const uint32_t size = header[0];
		const uint32_t length = header[1];
		if (size > saltwind::MAX_BYTES || length > size + 4 + saltwind::MAX_SPANS * 12) {
			return 1;
		}
		std::vector<uint8_t> frame(length), data(size);
		if (std::fread(frame.data(), 1, length, stdin) != length ||
				!saltwind::restore(frame.data(), length, data.data(), size) ||
				std::fwrite(data.data(), 1, size, stdout) != size) {
			return 1;
		}
	}
	return std::ferror(stdin) ? 1 : 0;
}
