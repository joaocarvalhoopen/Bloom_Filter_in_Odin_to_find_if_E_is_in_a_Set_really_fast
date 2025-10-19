all:
	odin build . -out:test_bloom_filter.exe -o:speed -microarch:native -no-bounds-check

clean:
	rm -f test_bloom_filter.exe

run:
	./test_bloom_filter.exe
