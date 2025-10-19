package bloom_filter

import "core:fmt"
import "core:math"
import "core:math/rand"
import "core:slice"
import "core:strings"
import "core:time"
import "core:os"

import "core:hash"

// MurmurHash3 is complex. For this we'll use
// two well-known, simple string hashes: djb2 and sdbm.

// djb2 hash function
djb2_hash :: #force_inline proc "contextless" ( str : string ) -> u64 {
    hash : u64 = 5381

    for i in 0 ..< len( str ) {
        
        // c : i32 = i32( str[ i ] ) 
        c : i32 =  i32( str[ i ] ) 
        hash = ( ( hash << 5 ) + hash ) + u64( c )       // hash * 33 + c
    }
    return hash
}

// sdbm hash function
sdbm_hash :: #force_inline proc "contextless" ( str : string ) -> u64 {

    hash : u64 = 0
    
    for i in 0 ..< len( str ) {

        // c : i32 = i32( str[ i ] ) 
        c : i32 = i32( str[ i ] )  
        hash = u64( c ) + ( hash << 6 ) + ( hash << 16 ) - hash
    }
    return hash
}

// Bloom Filter Implementation

Bloom_Filter :: struct {
 
    bits         : [ ]u8,   // The bit array
    size_in_bits : int,      // Size of the bit array
    num_hashes   : int     // Number of hash functions ( k )
}

// Function to set a bit in the bit array.
set_bit :: proc "contextless"  ( filter    : ^Bloom_Filter,
                  bit_index : int ) {

    byte_index : int = bit_index / 8
    bit_in_byte : u8 = u8( bit_index % 8 )
    filter.bits[ byte_index ] |= ( 1 << bit_in_byte )
}

// Function to check a bit in the bit array.
// Returns true ( 1 ) if the bit is set, false ( 0 ) otherwise.
check_bit :: proc "contextless" ( filter    : ^Bloom_Filter,
                    bit_index : int ) -> 
                    bool {

    byte_index : int = bit_index / 8
    bit_in_byte : u8 = u8( bit_index % 8 )
    return ( filter.bits[ byte_index ] & ( 1 << bit_in_byte ) ) != 0
}

// Creates and initializes a new Bloom filter.
//    m - size of the filter in bits
//    k - number of hash functions
bloom_create :: proc ( m : int,
                       k : int ) ->
                       ^Bloom_Filter {

    filter : ^Bloom_Filter = new( Bloom_Filter )
    if filter == nil {
       
       return nil
    }

    filter.size_in_bits = m
    filter.num_hashes = k

    // Calculate size in bytes, rounding up ( ceiling )
    size_in_bytes : int = ( m + 7 ) / 8
    
    // calloc allocates and zeroes out the memory, which is perfect for a bit array
    filter.bits = make( [ ]u8, size_in_bytes )
    if filter.bits == nil {
        
        free( filter )
        return nil
    }
    return filter
}

// Frees all memory associated with the Bloom filter.
bloom_destroy :: proc ( filter : ^Bloom_Filter ) {

    if filter == nil {
       
       return
    }
    delete( filter.bits )
    free( filter )
}

// Gets the k th hash value for an item.
// We use the Kirsch-Mitzenmacher double hashing trick:
// h_i(x) = (h1(x) + i * h2(x)) % m
get_hash :: #force_inline proc "contextless" ( filter : ^Bloom_Filter,
                   item   : string,
                   i      : int ) ->
                   u64 {

    hash1 : u64 = djb2_hash( item )
    hash2 : u64 = sdbm_hash( item )
    return ( hash1 + u64( i ) * hash2 ) % u64( filter.size_in_bits )
}

// Adds an item to the Bloom filter.
bloom_add :: proc ( filter : ^Bloom_Filter,
                    item   : string ) {

    for i in 0 ..< filter.num_hashes {

        bit_to_set : u64 = get_hash( filter, item, i )
        set_bit( filter, int( bit_to_set ) )
    }
}

// Checks if an item is in the Bloom filter.
//    returns:
//       false ( 0 ): The item is definitely not in the set.
//       true  ( 1 ):  The item is possibly in the set ( could be a false positive ).
//
bloom_check :: proc ( filter : ^Bloom_Filter,
                      item : string ) -> 
                      bool {

    for i in 0 ..< filter.num_hashes {
        
        bit_to_check : u64 = get_hash( filter, item, i )
        if !check_bit( filter, int( bit_to_check ) ) {
            
            // If any bit is 0, it was definitely not added
            return false
        }
    }
    
    // All bits are 1. It is possibly present.
    return true
}

// Linear Set ( Normal ) Implementation

Linear_Set :: struct {

    items    : [ dynamic ]string,    // Dynamic array of string pointers
    count    : int,                  // Number of items currently in the set
    capacity : int                   // Max number of items
}

// Creates a new, empty linear set.
linear_create :: proc ( capacity : int ) ->
                        ^Linear_Set {

    set : ^Linear_Set = new( Linear_Set )
    if set == nil {
       
       return nil
    }

    set.count = 0
    set.capacity = capacity
    set.items = make( [ dynamic ]string, capacity )
    if set.items == nil {
        
        free( set )
        return nil
    }
    return set
}

// Frees all memory associated with the linear set, including all strings.
linear_destroy :: proc ( set : ^Linear_Set ) {

    if set == nil {
   
        return
    }
    
    // Free each individual string that was copied
    for i in 0 ..< set.count {
        
        delete( set.items[ i ] )
    }
    
    // Free the array of pointers
    delete( set.items )
    // Free the struct itself
    free( set )
}

// Adds an item to the linear set.
// Uses strdup to make a copy of the string.
// 
linear_add :: proc ( set  : ^Linear_Set,
                     item : string ) {

    if set.count >= set.capacity {
        
        // In a real app, you'd realloc. For this test, we just stop.
        fmt.printfln( "Linear set full!" )
        return
    }
    // strdup allocates memory and copies the string
    // set.items[set->count] = strdup(item);
    
    //append_elem( & set^.items, strings.clone( item ) )
    
    set.items[ set.count ] = strings.clone( item )
    set.count += 1
}

// Checks if an item is in the linear set by checking one by one.
//   returns:
//      false ( 0 ) : The item is not in the set.
//      true  ( 1 ) :  The item is in the set.
// 
linear_check :: proc ( set  : ^Linear_Set,
                       item : string ) ->
                       bool {

    for i in 0 ..< set.count {
        
        if set.items[ i ] == item {
            
            return true    // Found!
        }
    }
    
    return false   // Not found
}

//
// Test and Comparison
//


/*
You can get those "m" and "p" numbers by using the standard formulas for
finding the optimal Bloom filter parameters.

===>>> The calculations are based on two inputs you must decide on first:

    n = The number of items you plan to add ( e.g., 1000 ).

    p = The acceptable false positive probability ( e.g., 0.01 for 1% ).

    
==>> You calculate the required size of the bit array ( m ) to achieve your
     desired false positive rate.
    
    Formula:
       
         m = − ( n x ln( p ) ) / ( ln( 2 ) )^2
       
    It's the theoretical minimum number of bits needed rounded up.
    
    
==>> Calculate the Number of Hashes ( k )
    
    Once you have the size m, you calculate the optimal number of hash
    functions ( k ) that minimizes false positives for that size.
    
    Formula:
       
        k = (m/n) x ln( 2 )
        
    And this is the number of hashs needed.

*/


/*

#define NUM_ITEMS_TO_ADD 1000
#define NUM_ITEMS_TO_CHECK 1000

// Bloom filter parameters: m (bits) and k (hashes)
// For 1000 items and a 1% false positive rate, m = 9585 (so we'll use 10000) and k = 7
#define FILTER_SIZE_BITS 10000
#define NUM_HASHES 7

*/

//
// -------
// 


/*
n = 1_000_000
p = 0.01   1 %

m = − ( n x ln( p ) ) / ( ln( 2 ) )^2

m = -( 1_000_000 x ln( 0.01 ) ) / ( ln( 2 )^2 )

m = 9585058,377367439

final
m = 10_000_000




k = (m/n) x ln( 2 )

k = (9585058,38 / 1_000_000) x ln( 2 )

k = 6,643856192

final
k = 7

*/


/*

#define NUM_ITEMS_TO_ADD   1000000
#define NUM_ITEMS_TO_CHECK 100000


#define FILTER_SIZE_BITS 10000000
#define NUM_HASHES 7

*/

//
// -------
// 

/*
n = 10_000
p = 0.01   1 %

m = − ( n x ln( p ) ) / ( ln( 2 ) )^2

m = -( 10_000 x ln( 0.01 ) ) / ( ln( 2 )^2 )

m = 95850,583773674

final
m = 100_000




k = (m/n) x ln( 2 )

k = (95850,58 / 10_000) x ln( 2 )

k = 6,643855928

final
k = 7

*/

/*

NUM_ITEMS_TO_ADD   :: 10000
NUM_ITEMS_TO_CHECK :: 10000

FILTER_SIZE_BITS   :: 100000
NUM_HASHES         :: 7

*/

//
// -------
// 

/*
n = 100_000
p = 0.01   1 %

m = − ( n x ln( p ) ) / ( ln( 2 ) )^2

m = -( 100_000 x ln( 0.01 ) ) / ( ln( 2 )^2 )

m = 958505,83773674

final
m = 1_000_000




k = (m/n) x ln( 2 )

k = (958505,8 / 100_000) x ln( 2 )

k = 6,643855928

final
k = 7

*/


NUM_ITEMS_TO_ADD   :: 100_000
NUM_ITEMS_TO_CHECK :: 100_000

FILTER_SIZE_BITS   :: 1_000_000
NUM_HASHES         :: 7



test_bloom_filter :: proc ( ) {
    
    fmt.printfln( "===>>> Bloom Filter vs. Linear Search Comparison" )
    fmt.printfln( "Items to add: %d", NUM_ITEMS_TO_ADD )
    fmt.printfln( "Bloom Filter Size: %d bits", FILTER_SIZE_BITS )
    fmt.printfln( "Bloom Filter Hashes: %d\n", NUM_HASHES )

    // 1. Create the data structures
    bf : ^Bloom_Filter = bloom_create( FILTER_SIZE_BITS, NUM_HASHES )
    ls : ^Linear_Set   = linear_create( NUM_ITEMS_TO_ADD )

    if bf == nil || ls == nil {
        
        fmt.printfln( "Error creating structures." )
        os.exit( -1 )
    }

    // char item_buffer[50];
    item_buffer : strings.Builder = strings.builder_make( )
    
    
    // 2. Add Phase: Add 1000 items to both
    fmt.printfln( "\nAdding %d items to both structures...", NUM_ITEMS_TO_ADD )
    
    start := time.tick_now()

    for i in 0 ..< NUM_ITEMS_TO_ADD {
    
        // fmt.sbprintf( & item_buffer, "item_%d", i ); // e.g., "item_0", "item_1"
        // bloom_add( bf, strings.to_string( item_buffer ) )
        // strings.builder_reset( & item_buffer )
        
        fmt.sbprint( & item_buffer, "item_", i, sep = "" ); // e.g., "item_0", "item_1"
        
        // fmt.printfln( "%s", strings.to_string( item_buffer ) )
        
        bloom_add( bf, strings.to_string( item_buffer ) )
        strings.builder_reset( & item_buffer )
    }
    
    cpu_time_used_1 := time.tick_since( start )

    fmt.printfln( "  Bloom Filter Add Time:  %f ", cpu_time_used_1 )

    start = time.tick_now()
     
    for i in 0 ..< NUM_ITEMS_TO_ADD {
        
        // fmt.sbprintf( & item_buffer, "item_%d", i )
        // linear_add( ls, strings.to_string( item_buffer ) )
        // strings.builder_reset( & item_buffer )
         
        fmt.sbprint( & item_buffer, "item_", i, sep = "" )
        linear_add( ls, strings.to_string( item_buffer ) )
        strings.builder_reset( & item_buffer )
    }
    
    cpu_time_used_2 := time.tick_since( start )
    
    fmt.printfln( "  Linear Set Add Time:    %f ( includes clone_string ) times: %fx ",
                  cpu_time_used_2,
                  time.duration_microseconds( cpu_time_used_2 ) / time.duration_microseconds( cpu_time_used_1 ) )


    // 3. Check Phase 1: Check for 1000 items that ARE in the set
    fmt.printfln( "\nChecking for %d items present in the set...", NUM_ITEMS_TO_ADD )
    bf_found : int = 0
    ls_found : int = 0

    start = time.tick_now()
    
    // for (int i = 0; i < NUM_ITEMS_TO_ADD; i++) {
    for i in 0 ..< NUM_ITEMS_TO_CHECK {
        
        // fmt.sbprintf( & item_buffer, "item_%d", i )
        
        fmt.sbprint( & item_buffer, "item_", i, sep = "" )
        
        if bloom_check( bf, strings.to_string( item_buffer ) ) {
            
            bf_found += 1
        }
        strings.builder_reset( & item_buffer )
    }
    
    cpu_time_used_1 = time.tick_since( start )
    
    fmt.printfln( "  Bloom Filter Check Time:  %f ( Found %d/%d )",
                  cpu_time_used_1, bf_found, NUM_ITEMS_TO_ADD);

    start = time.tick_now()
    
    // for (int i = 0; i < NUM_ITEMS_TO_ADD; i++) {
    for i in 0 ..< NUM_ITEMS_TO_CHECK {
        
        // fmt.sbprintf( & item_buffer, "item_%d", i )
        
        fmt.sbprint( & item_buffer, "item_", i, sep = "" )
        
        if linear_check( ls, strings.to_string( item_buffer ) ) {
            
            ls_found += 1
        }
        strings.builder_reset( & item_buffer )
    }
    
    cpu_time_used_2 = time.tick_since( start )
    
    
    
    fmt.printfln( "  Linear Set Check Time:    %f , times : %f x, ( Found %d/%d )",
        cpu_time_used_2,
        time.duration_microseconds( cpu_time_used_2 ) / time.duration_microseconds( cpu_time_used_1 ),
        ls_found,
        int( NUM_ITEMS_TO_ADD ) )


    // 4. Check Phase 2: Check for 1000 items that ARE NOT in the set
    fmt.printfln( "\nChecking for %d items absent from the set...", int( NUM_ITEMS_TO_CHECK ) )
    false_positives : int = 0
    ls_not_found    : int = 0

    start = time.tick_now()
    
    for i in NUM_ITEMS_TO_ADD ..< NUM_ITEMS_TO_ADD + NUM_ITEMS_TO_CHECK {
        
        fmt.sbprintf( & item_buffer, "item_%d", i ); // e.g., "item_1000", "item_1001"
        if bloom_check( bf, strings.to_string( item_buffer ) ) {
            
            false_positives += 1
        }
        strings.builder_reset( & item_buffer )
    }
    
    cpu_time_used_1 = time.tick_since( start )
    
    fmt.printfln( "  Bloom Filter Check Time:  %f ( False Positives: %d/%d )",
                  cpu_time_used_1, false_positives, NUM_ITEMS_TO_CHECK )

    start = time.tick_now()
    
    for i in NUM_ITEMS_TO_ADD ..< NUM_ITEMS_TO_ADD + NUM_ITEMS_TO_CHECK {
        
        fmt.sbprintf( & item_buffer, "item_%d", i )
        if !linear_check( ls, strings.to_string( item_buffer ) ) {
            
            ls_not_found += 1
        }
        strings.builder_reset( & item_buffer )
    }
    
    cpu_time_used_2 = time.tick_since( start )
    
    fmt.printf( "  Linear Set Check Time:    %f , times: %f x, ( Correctly Not Found: %d/%d )\n",
        cpu_time_used_2,
        time.duration_microseconds( cpu_time_used_2 ) / time.duration_microseconds( cpu_time_used_1 ),
        ls_not_found,
        int( NUM_ITEMS_TO_CHECK ) )

    
    // 5. Cleanup
    bloom_destroy( bf )
    linear_destroy( ls )
}
