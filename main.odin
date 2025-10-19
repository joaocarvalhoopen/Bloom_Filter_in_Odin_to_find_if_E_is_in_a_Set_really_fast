package main

import "core:fmt"

import "./bloom_filter"

main :: proc ( ) {
    
    fmt.printfln( "\n\nBegin Bloom Filter to find if an elment e is in a set with a small probability of false negatives...\n\n" )
    
    bloom_filter.test_bloom_filter( )
    
    fmt.printfln( "\n\n... end Bloom Filter to find if an elment e is in a set with a small probability of false negatives.\n\n" )
}
