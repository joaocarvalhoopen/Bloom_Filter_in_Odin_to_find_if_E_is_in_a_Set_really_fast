# Bloom Filter in Odin to find if E is in a Set really fast
Bloom Filter to find if an elment E is in a Set with a small probability of false negatives.

## Description
A Bloom Filter allows you to be certain that if an element E is present on a Set it will find it, and if the element is not present it can give a response with a small probability, and that percentage can be specified and inserted into the code and parameter design. But it does this very fast in constant time because it is based on calculating hashs.

## How fast are Bloom Filters

```
./test_bloom_filter.exe


Begin Bloom Filter to find if an elment e is in a set with a small probability of false negatives...


===>>> Bloom Filter vs. Linear Search Comparison
Items to add        : 100_000
Bloom Filter Size   : 1_000_000 bits
Bloom Filter Hashes : 7


Adding 100000 items to both structures...
  Bloom Filter Add Time:  12.094868ms
  Linear Set Add Time:    8.843027ms ( includes clone_string ) times: 0.731x 

Checking for 100000 items present in the set...
  Bloom Filter Check Time:  12.054728ms ( Found 100_000/100_000 )
  Linear Set Check Time:    5.536806991s , times : 459.306 x, ( Found 100_000/100_000 )

Checking for 100000 items absent from the set...
  Bloom Filter Check Time:  11.446068ms ( False Positives: 2_350/100_000 )
  Linear Set Check Time:    4.954631374s , times: 432.868 x, ( Correctly Not Found: 100_000/100_000 )


... end Bloom Filter to find if an elment e is in a set with a small probability of false negatives.

```

## Calculating the constants for a specific element size and percentage of false negatives

```

You can get those "m" and "p" numbers by using the standard
formulas for finding the optimal Bloom filter parameters.

===>>> The calculations are based on two inputs you must
       decide on first:

    n = The number of items you plan to add ( e.g., 1000 ).

    p = The acceptable false positive probability ( e.g., 0.01 for 1% ).

    
==>> You calculate the required size of the bit array ( m )
     to achieve your desired false positive rate.
    
    Formula:
       
         m = − ( n x ln( p ) ) / ( ln( 2 ) )^2
       
    It's the theoretical minimum number of bits needed rounded up.
    
    
==>> Calculate the Number of Hashes ( k )
    
    Once you have the size m, you calculate the optimal number
    of hash functions ( k ) that minimizes false positives for
    that size.
    
    Formula:
       
        k = (m/n) x ln( 2 )
        
    And this is the number of hashs needed.


NUM_ITEMS_TO_ADD   :: 100_000
NUM_ITEMS_TO_CHECK :: 100_000

FILTER_SIZE_BITS   :: 1_000_000
NUM_HASHES         :: 7

```

## License
MIT Open Source License

## Have fun
Best regards, <br>
Joao Carvalho
