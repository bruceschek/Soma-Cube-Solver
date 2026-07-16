//
//  main.swift
//  CubePuzzle-test
//
//  Created by Bruce Schechter on 6/3/23.
//
// Some terminology:
// "piece" - An identifier of one of the seven possible pieces of the puzzle. A "piece" alone does not
//     identify the specific position of one placement of that piece.
// "place" - A specific position in which one of the pieces is placed.  A place is specific to a piece,
//     while a piece can exist within a large number (40-10-ish) possible places.  A place corresponds
//     only to one and only one piece.
// "solution" - A solution is an array of Places, in order of placement. (In the end, order of placement
//     need not matter.  But some orchestrations may optimmize to build from bottom to top (as humans
//     would do with physical blocks) in which case order matters.

// Interpretation (visually) of i, j, k (i.e., x, y, z axes)...
// i - up/down vertically, j - identifies horizontal block, k - index horizontal within a block
// I think of the left block as bottom and right block as top
// So, when scoring an element, give 2 pts for left block (j==0) and 0 pts for right block (j==2)
// -----------------------------
// | 0 0 0 | | 0 0 0 | | 0 0 0 | i == 0
// | 0 0 0 | | 0 0 0 | | 0 1 0 | i == 1
// | 0 0 0 | | 0 0 0 | | 1 1 1 | i == 2
// -----------------------------
//  j == 2    j == 1    j == 0
// k=0 1 2   k=0 1 2   k=0 1 2


import Foundation

let emojiChars = Array("-🔴🔶🟡🟩🔵💜♠️")  // we need no zero'th element, so the "-" is just a placeholder

let zeroMatrix: [[[Int]]] = [
    [[0, 0, 0], [0, 0, 0], [0, 0, 0]],
    [[0, 0, 0], [0, 0, 0], [0, 0, 0]],
    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
]

//The Actual Seven pieces defined....
// Note:  within the 3x3x3 matrix for each piece, a 0 implies empty, while a number
//    within the matrix is an Int in range of 1-7 and correlates to one of p1V-p7P.
//    Later, once these pieces have been assembled into a completed puzzle, then
//    these Ints can be used to look up full info on the individual pieces.

// The only piece made of only 3 blocks, in V shape
let p1V: [[[Int]]] = [
    [[1, 1, 0], [0, 0, 0], [0, 0, 0]],
    [[1, 0, 0], [0, 0, 0], [0, 0, 0]],
    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
]

// A row of three blocks with one added below the left side.
let p2L: [[[Int]]] = [
    [[2, 2, 2], [0, 0, 0], [0, 0, 0]],
    [[2, 0, 0], [0, 0, 0], [0, 0, 0]],
    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
]

// A row of three blocks with one added below the center.
let p3T: [[[Int]]] = [
    [[3, 3, 3], [0, 0, 0], [0, 0, 0]],
    [[0, 3, 0], [0, 0, 0], [0, 0, 0]],
    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
]

//Bent tetromino with block placed on outside of clockwise side.
let p4Z: [[[Int]]] = [
    [[4, 4, 0], [0, 0, 0], [0, 0, 0]],
    [[0, 4, 4], [0, 0, 0], [0, 0, 0]],
    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
]

// Unit cube placed on top of clockwise side. Chiral in 3D. (Left arm)
// "Chiral" means there is no orientation that displays mirror-image symmetry.
let p5A: [[[Int]]] = [
    [[5, 5, 0], [0, 0, 0], [0, 0, 0]],
    [[0, 5, 0], [0, 5, 0], [0, 0, 0]],
    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
]

// Unit cube placed on top of anticlockwise side. Chiral in 3D. (Right arm)
let p6B: [[[Int]]] = [
    [[6, 6, 0], [6, 0, 0], [0, 0, 0]],
    [[0, 6, 0], [0, 0, 0], [0, 0, 0]],
    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
]

// Unit cube placed on bend. Not chiral in 3D
let p7P: [[[Int]]] = [
    [[7, 7, 0], [7, 0, 0], [0, 0, 0]],
    [[7, 0, 0], [0, 0, 0], [0, 0, 0]],
    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
]


class Piece: Equatable, Hashable {
    var name: String
    var ordinality: Int
    var symbol: String                 // a specific color emoji, correlated beteen Piece and color
    var originalArray: [[[Int]]]
    var originalUInt: UInt
    var rotCount = 0                   // count of all possible rotations of the original definition array
    var rotAndTransCount = 0           // count of all possible rotations combined with all translations
                                       //   of those rotoations
    var allPlaces = [Place]()
    var scoredPositions = [ScoredPosition]()
    
    init( name: String,
          ordinality: Int,
          originalArray: [[[Int]]],
          originalUInt: UInt
        )
    {
        self.name = name
        self.ordinality = ordinality
        self.symbol = String( emojiChars[ordinality] )
        self.originalArray = originalArray
        self.originalUInt = originalUInt
    }
    
    static func == (lhs: Piece, rhs: Piece) -> Bool {
        return lhs.ordinality == rhs.ordinality
    }
    
    func hash(into hasher: inout Hasher) { // use the synthesized implementation of hash(into:)
        hasher.combine(ordinality)
    }
    
    var description: String {
        return name + String(emojiChars[ordinality])
    }
}

struct Place: Equatable, Hashable {
    var piece: Piece
    var id: UInt
    var matrix:  [[[Int]]]
    
    static func == (lhs: Place, rhs: Place) -> Bool {
        return ( lhs.piece == rhs.piece ) && ( lhs.id == rhs.id )
    }
  
    func hash(into hasher: inout Hasher) { // use the synthesized implementation of hash(into:)
        hasher.combine(piece)
        hasher.combine(id)
    }
    
    var description: String {
        return "Place: Piece(\(piece.symbol)), id:(\(id))"
    }
}

class ScoredPosition: Hashable {
    let place:      Place
    let score:      Int
    
    init( place: Place, score: Int) {
        self.place = place
        self.score = score
    }
    
    static func == (lhs: ScoredPosition, rhs: ScoredPosition) -> Bool {
        return lhs.score == rhs.score && lhs.place == rhs.place
    }
    
    func hash(into hasher: inout Hasher) { // use the synthesized implementation of hash(into:)
        hasher.combine(score)
        hasher.combine(place)
    }
}

// A solution is a sequence of places (placements) that leads to a completed puzzle.
// Each has a unique id.  Each time a new solution is found, we'll compare every possible rotation of that
//    new solution against this one, to eliminate duplications (that are identical given rotations.)
struct Solution {
    let sequenceOfPlaces:   [Place]
    let id:                 Decimal
}

// **********************************************************************
// Rotation and translation functions
// **********************************************************************


func rotateMatrix90Degrees(matrix: [[[Int]]]) -> [[[[Int]]]] {
    // var rotatedMatrices: [[[Int]]] = []
    // var rotatedMatrices: [[[[Int]]]]
    
    var rotatedMatrices: [[[[Int]]]] = Array(repeating: Array(repeating: Array(repeating: Array(repeating: 0, count: 0), count: 0), count: 0), count: 0)

    // Rotate around each axis (X, Y, Z)
    for xRotation in 0...3 {
        for yRotation in 0...3 {
            for zRotation in 0...3 {
                var rotatedMatrix = matrix
                
                // Apply X-axis rotation
                for _ in 0..<xRotation {
                    rotatedMatrix = rotateXAxis(matrix: rotatedMatrix)
                }
                
                // Apply Y-axis rotation
                for _ in 0..<yRotation {
                    rotatedMatrix = rotateYAxis(matrix: rotatedMatrix)
                }
                
                // Apply Z-axis rotation
                for _ in 0..<zRotation {
                    rotatedMatrix = rotateZAxis(matrix: rotatedMatrix)
                }
                
                rotatedMatrices.append(rotatedMatrix)
            }
        }
    }
    
    return rotatedMatrices
}

func rotateXAxis(matrix: [[[Int]]]) -> [[[Int]]] {
    let rotatedMatrix = matrix.map { rotateLayer90Degrees(layer: $0) }
    return rotatedMatrix
}

func rotateYAxis(matrix: [[[Int]]]) -> [[[Int]]] {
    let rotatedMatrix = matrix[0].indices.map { columnIndex in
        Array( matrix.indices.map { layerIndex in
            matrix[layerIndex][columnIndex]
        }.reversed() )
    }
    return rotatedMatrix
}

func rotateZAxis(matrix: [[[Int]]]) -> [[[Int]]] {
    let rotatedMatrix = Array(matrix.reversed())
    return rotatedMatrix
}

func rotateLayer90Degrees(layer: [[Int]]) -> [[Int]] {
    let n = layer.count
    var rotatedLayer: [[Int]] = Array(repeating: Array(repeating: 0, count: n), count: n)
    
    for i in 0..<n {
        for j in 0..<n {
            rotatedLayer[i][j] = layer[n - 1 - j][i]
        }
    }
    return rotatedLayer
}

func translateMatrix(from m: [[[Int]]], deltaI di: Int,
                     deltaJ dj: Int, deltaK dk: Int) -> [[[Int]]]! {
    var m2 = zeroMatrix // array is struct, so this makes a local copy
    
    for i in 0..<m.count {
        for j in 0..<m[i].count {
            for k in 0..<m[i][j].count {
                if m[i][j][k] != 0 {
                    let (i2, j2, k2) = (i + di, j + dj, k + dk)
                    if i2 > 2 || i2 < 0 || j2 > 2 || j2 < 0 || k2 > 2 || k2 < 0 {
                        return nil
                    }
                    m2[i2][j2][k2] = m[i][j][k]
                }
            }
        }
    }
    
    return m2
}

// **********************************************************************
// Other utility functions
// **********************************************************************

func arrayToString(from array: [[[Int]]]) -> String {
    var s = ""
    
    // Interpretation (visually) of i, j, k...
    // i - up/down vertically, j - identifies horizontal block, k - index horizontal within a block
    // I think of the left block as bottom and right block as top
    // So, when scoring an element, give 2 pts for left block (j==0) and 0 pts for right block (j==2)
    for i in 0..<array.count {
        for j in 0..<array[i].count {
            s += "| "
            for k in 0..<array[i][j].count {
                let value = array[i][j][k]
                s += ( value != 0 ? String(value) : "0" ) + " "
            }
            s += "| "
        }
        s += "\n"
    }
    return s + "\n----------------------------------------------"
}

func compressToUInt(from array: [[[Int]]]) -> UInt {
    var result: UInt = 0
    var bit: UInt = 1

    for i in 0..<array.count {
        for j in 0..<array[i].count {
            for k in 0..<array[i][j].count {
                if array[i][j][k] != 0 {
                    result |= bit
                }
                bit <<= 1
            }
        }
    }
    return result
}

// Take a sequences of places (presumably leading to a successful solution to the game), and use
// that info to populate an array (made up of Ints 1-7) representing that full solution
func expandPlaceSequenceToFullArray(from places: [Place]) -> [[[Int]]] {
    var m = Array(repeating: Array(repeating: Array(repeating: 0, count: 3), count: 3), count: 3)
    for place in places {
        let placeMatrix = expandToArray(from: place.id)
        for i in 0..<m.count {
            for j in 0..<m[i].count {
                for k in 0..<m[i][j].count {
                    let value = placeMatrix[i][j][k]
                    if value > 0 {
                        m[i][j][k] = value
                    }
                }
            }
        }
    }
    return m
}


// This helper function gives us a means of creating a single, unique identifier (type Decimal) for
//   any given sequence of places that completes the puzzle.
func encodePlaceSequenceAsDecimal(from places: [Place]) -> Decimal {
    var result: Decimal = 0
    var powerOfTen: Decimal = 1
    let solutionMatrix = expandPlaceSequenceToFullArray(from: places)

    for i in 0..<solutionMatrix.count {
        for j in 0..<solutionMatrix[i].count {
            for k in 0..<solutionMatrix[i][j].count {
                let value = solutionMatrix[i][j][k]
                // debug
                if ( value == 0 ) || ( value > 7 ) {
                    print("Houston Problem!!! in encodePlaceSequenceAsDecimal() !!!  #49268")
                }
                result += Decimal(value) * powerOfTen
                powerOfTen *= Decimal(10)
            }
        }
    }
    return result
}

// Low score for left/bottom level, high score for right/top level
// Since we build from bottom to top, we priortize positions with lower score.
func scoreOnJAxis(from m: [[[Int]]]) -> Int {
    var score: Int = 0

    for i in 0..<m.count {
        for j in 0..<m[i].count {
            for k in 0..<m[i][j].count {
                let value = m[i][j][k]
                if  value != 0 {
                    score += j * value
                }
            }
        }
    }
    return score
}

func expandToArray(from uint: UInt) -> [[[Int]]] {
    var result = [[[Int]]]()
    var bit: UInt = 1

    for _ in 0..<3 {
        var inner1 = [[Int]]()
        for _ in 0..<3 {
            var inner2 = [Int]()
            for _ in 0..<3 {
                if (uint & bit) != 0 {
                    inner2.append(1)
                } else {
                    inner2.append(0)
                }
                bit <<= 1
            }
            inner1.append(inner2)
        }
        result.append(inner1)
    }

    return result
}

func printTheSevenPieces() {
    var s = arrayToString(from: p1V)
    print("piece 1, V")
    print(s)

    s = arrayToString(from: p2L)
    print("piece 2, L")
    print(s)

    s = arrayToString(from: p3T)
    print("piece 3, T")
    print(s)

    s = arrayToString(from: p4Z)
    print("piece 4, z")
    print(s)

    s = arrayToString(from: p5A)
    print("piece 5, A")
    print(s)

    s = arrayToString(from: p6B)
    print("piece 6, B")
    print(s)

    s = arrayToString(from: p7P)
    print("piece 7, P")
    print(s)
}

//func printSequencialColorBoards(places: [UInt]) {
//    for n in 1...places.count {
//        let firstNPlaces = Array( places.prefix(n) )
//
//        print("-------------------------------------------------------")
//        print("place #\(n)")
//        let tempArrayOfOne = [places[n-1]]
//        printColorBoardFromUInts(places: tempArrayOfOne)
//
//        print("Game board, up to this point")
//        printColorBoardFromUInts(places: firstNPlaces)
//    }
//    print("-------------------------------------------------------")
//
//}

func printColorBoardFromPlaces(places: [Place]) {
    
    var m = Array(repeating: Array(repeating: Array(repeating: "⚪️", count: 3), count: 3), count: 3)
    var s = ""
    
    for place in places {
        let placeMatrix = place.matrix
        for i in 0..<m.count {
            for j in 0..<m[i].count {
                for k in 0..<m[i][j].count {
                    let value = placeMatrix[i][j][k]
                    if value > 0 {
                        m[i][j][k] = String(emojiChars[value])
                    }
                }
            }
        }
    }
    
    for i in 0..<m.count {
        for j in 0..<m[i].count {
            s += "| "
            for k in 0..<m[i][j].count {
                s += m[i][j][k] + " "
            }
            s += "| "
        }
        s += "\n"
    }
    s += "\n----------------------------------------------"
    print(s)
    
}

    func getPieces() -> [Piece] {    // ( [Piece], [[[[Int]]]], [UInt] ) {

//    var piecesAsArray = [[[[Int]]]]()
//    piecesAsArray.append(p1V)
//    piecesAsArray.append(p2L)
//    piecesAsArray.append(p3T)
//    piecesAsArray.append(p4Z)
//    piecesAsArray.append(p5A)
//    piecesAsArray.append(p6B)
//    piecesAsArray.append(p7P)

    var pieces = [Piece]()
    pieces.append(Piece(name: "p1V", ordinality: 1, originalArray: p1V, originalUInt: compressToUInt(from: p1V)))
    pieces.append(Piece(name: "p2L", ordinality: 2, originalArray: p2L, originalUInt: compressToUInt(from: p2L)))
    pieces.append(Piece(name: "p3T", ordinality: 3, originalArray: p3T, originalUInt: compressToUInt(from: p3T)))
    pieces.append(Piece(name: "p4Z", ordinality: 4, originalArray: p4Z, originalUInt: compressToUInt(from: p4Z)))
    pieces.append(Piece(name: "p5A", ordinality: 5, originalArray: p5A, originalUInt: compressToUInt(from: p5A)))
    pieces.append(Piece(name: "p6B", ordinality: 6, originalArray: p6B, originalUInt: compressToUInt(from: p6B)))
    pieces.append(Piece(name: "p7P", ordinality: 7, originalArray: p7P, originalUInt: compressToUInt(from: p7P)))
    return pieces
}

// Some terminology:
// "pieces" are generic shapes of each of the seven possible pieces of the puzzle.
// "places"...  each piece can be placed in any of many different places.  So, "places" refers to all
//   possible locations of each of the pieces. But a specific "place" is tied specifically to one "piece".
//func recursePlay( remainingPieces: [Piece],
//                  previousBitString: UInt,
//                  piecesAddedInOrder: [Piece],
//                  placesAddedInOrder: [UInt],
//                  solutions: inout [[UInt]] ) {
//    var remainingPiecesLocal = remainingPieces // keep a local copy on local stack, and not affect the caller
//    var bitString = previousBitString       // local copy, to allow addional bits to be added here
//    var piecesAddedInOrderNew = piecesAddedInOrder
//    var placesAddedInOrderNew = placesAddedInOrder
//
//    // Grab a random (remaining, un-pplayed) piece...
//    // if only one remains, then use it.  If >1, then pick a random element
//    let upperBound = remainingPiecesLocal.count - 1
//    let i = ( upperBound == 0 ) ? 0 : Int.random(in: 0..<upperBound)
//    let piece: Piece = remainingPiecesLocal.remove(at: i)  // remove and return that piece from the collection
//    var scoredPositions = piece.scoredPositions // local copy, so we can remove/test them one by one
//    // var winFound = false
//    while scoredPositions.count > 0 {
//        let upperBound = scoredPositions.count - 1
//        // if only one remains, then use it.  If >1, then pick a random element
//        let j = scoredPositions.count == 1 ? 0 : Int.random(in: 0..<upperBound)
//
//        let position = (scoredPositions.remove(at: j)).position  // remove and return that piece from the collection
//        if position & bitString == 0 {
//            bitString = bitString | position
//            placesAddedInOrderNew.append( position )
//            piecesAddedInOrderNew.append( piece )
//            print("##########################################")
//            print("State of the board")
//            print("Latest piece played: \(piece.name), play #\(placesAddedInOrderNew.count)")
//
//            print("Remaining pieces, yet to be played:")
//            for p in remainingPiecesLocal { print(p.name) }
//
//            print("Played pieces:")
//            for p in piecesAddedInOrderNew { print(p.name) }
//
//            printColorBoardFromUInts(places: placesAddedInOrderNew)
//            if placesAddedInOrderNew.count == 7 {  // success!  We found a winning solution
//                solutions.append(placesAddedInOrderNew)
//                printSequencialColorBoards(places: placesAddedInOrderNew)
//                return
//            } else {
//                recursePlay(remainingPieces: remainingPiecesLocal,
//                            previousBitString: bitString,
//                            piecesAddedInOrder: piecesAddedInOrderNew,
//                            placesAddedInOrder: placesAddedInOrderNew,
//                            solutions: &solutions)
//            }
//        }
//        print()
//    }
//    return
//}

func recursePlaySequential( bitStringAccumulation: UInt,
                            remainingPieces: [Piece],
                            placesAddedInOrder: [Place],
                            solutions: inout [Solution] ) {
    
    
    // chose one of the remaining pieces, and explore all possible positions where it can be placed
    let upperBoundOfPieces = remainingPieces.count - 1
    for indexIntoPieces in 0...upperBoundOfPieces {
        var remainingPiecesNew = remainingPieces // keep a local copy on local stack, in prep for next recursive call
        let piece: Piece = remainingPiecesNew.remove(at: indexIntoPieces)  // remove and return the target piece
        let places = piece.allPlaces
        // let scoredPositions = piece.scoredPositions
        
        let upperBoundOfPlaces = places.count - 1
        for indexIntoPositions in 0...upperBoundOfPlaces {
            let place = places[indexIntoPositions]
            let placeBitString = place.id
            if placeBitString & bitStringAccumulation == 0 {
                // debug
                print("bitStringAccumulation: " + String(bitStringAccumulation, radix: 2) )
                print("placeBitString:        " + String(placeBitString,        radix: 2) )
                
                let bitStringNew = placeBitString | bitStringAccumulation  // local copy on the stack
                var placesAddedInOrderNew = placesAddedInOrder
                placesAddedInOrderNew.append( place )
//                printForDebug(piece, placesAddedInOrderNew, remainingPiecesNew, piecesAddedInOrderNew)
//                printColorBoardFromUInts(places: placesAddedInOrderNew)
                
                // debug - check for duplicates, which should NEVER happen
                if (Set(placesAddedInOrderNew)).count != placesAddedInOrderNew.count {
                    print("Houston Problem!!  DUPLICATES!!  9348")
                }
                
                if placesAddedInOrderNew.count <= 3 {
                    let s = placesAddedInOrderNew.map { String($0.piece.name) + " " }.joined()
                    print("Status: \(s), count of solutions: \(solutions.count)")
                }
                
                
                if placesAddedInOrderNew.count == 7 {  // success!  We found a winning solution
                    let decimalId = encodePlaceSequenceAsDecimal( from: placesAddedInOrder )
                    // todo - need to implent an actual, Decimal code properly in the following line..
                    let solution = Solution( sequenceOfPlaces: placesAddedInOrderNew, id: decimalId )
                    solutions.append( solution )
                    printColorBoardFromPlaces(places: placesAddedInOrderNew)
                    
                    // debug
                    print("Most recent solution, id=\(solution.id), and places....")
                    for place in solution.sequenceOfPlaces {
                        print("Piece: '\(String(place.piece.description))', place.id: \(place.id)")
                        let matrix = place.matrix
                        let s = arrayToString( from: matrix )
                        print(s)
                    }
                    
                    // printColorBoardFromUInts(places: placesAddedInOrderNew)
                    return
                }
                
                recursePlaySequential(bitStringAccumulation: bitStringNew,
                                      remainingPieces: remainingPiecesNew,
                                      placesAddedInOrder: placesAddedInOrderNew,
                                      solutions: &solutions)
            }
        }
    }
    return
}


fileprivate func printForDebug(_ piece: Piece, _ placesAddedInOrderNew: [UInt], _ remainingPiecesLocal: [Piece], _ piecesAddedInOrderNew: [Piece]) {
    print("##########################################")
    print("State of the board")
    print("Latest piece played: \(piece.name), play #\(placesAddedInOrderNew.count)")
    
    print("Remaining pieces, yet to be played:")
    for p in remainingPiecesLocal { print(p.name) }
    
    print("Played pieces:")
    for p in piecesAddedInOrderNew { print(p.name) }
}

func initializeDataStructures(_ pieces: inout [Piece] ) {
    let rotatedMatrices = rotateMatrix90Degrees(matrix: p3T)
    // the purpose of the dict structure is to assure uniqueness of each Place (due to its unique UInt code)
    var dictFromUIntToPlace = [ UInt : Place ]()
    //for m in rotatedMatrices {
    //    let bits = compressToUInt(from: m)
    //    dictFromBitsToArray[bits] = m
    //}

    for piece in pieces {
        let rotatedMatrices = rotateMatrix90Degrees(matrix: piece.originalArray)
        for m in rotatedMatrices {
            let bits = compressToUInt(from: m)
            let place = Place(piece: piece, id: bits, matrix: m)
            dictFromUIntToPlace[bits] = place
        }
        
        piece.rotCount = dictFromUIntToPlace.count
        var scoredPositions: Set<ScoredPosition> = []  // UInt: position, score: closeness to bottom level
        for place in dictFromUIntToPlace.values {
            let array = place.matrix
            for i in -2...2 {
                for j in -2...2 {
                    for k in -2...2 {
                        if let translated = translateMatrix(from: array, deltaI: i, deltaJ: j, deltaK: k) {
                            let bits = compressToUInt(from: translated)
                            let score = scoreOnJAxis(from: translated)
                            let place = Place(piece: piece, id: bits, matrix: translated)
                            dictFromUIntToPlace[bits] = place
                            let sp = ScoredPosition(place: place, score: score)
                            scoredPositions.insert( sp )
                        }
                    }
                }
            }
        }
        // convert from Set to Array, and sort it by score
        let scoredPositionsSorted = (Array(scoredPositions)).sorted(by: { $0.score < $1.score })
        piece.scoredPositions = scoredPositionsSorted
        piece.rotAndTransCount = dictFromUIntToPlace.count
        piece.allPlaces = Array(dictFromUIntToPlace.values)
    }
}


// **********************************************************************
// Real work here
// **********************************************************************

//printTheSevenPieces()
//print()

var pieces = getPieces()
initializeDataStructures( &pieces )

//let rotatedMatrices = rotateMatrix90Degrees(matrix: p3T)
//// the purpose of the dict structure is to assure uniqueness of each Place (due to its unique UInt code)
//var dictFromUIntToPlace = [ UInt : Place ]()
////for m in rotatedMatrices {
////    let bits = compressToUInt(from: m)
////    dictFromBitsToArray[bits] = m
////}
//
//for piece in pieces {
//    let rotatedMatrices = rotateMatrix90Degrees(matrix: piece.originalArray)
//    for m in rotatedMatrices {
//        let bits = compressToUInt(from: m)
//        let place = Place(piece: piece, id: bits, matrix: m)
//        dictFromUIntToPlace[bits] = place
//    }
//
//    piece.rotCount = dictFromUIntToPlace.count
//    var scoredPositions: Set<ScoredPosition> = []  // UInt: position, score: closeness to bottom level
//    for place in dictFromUIntToPlace.values {
//        let array = place.matrix
//        for i in -2...2 {
//            for j in -2...2 {
//                for k in -2...2 {
//                    if let translated = translateMatrix(from: array, deltaI: i, deltaJ: j, deltaK: k) {
//                        let bits = compressToUInt(from: translated)
//                        let score = scoreOnJAxis(from: translated)
//                        let place = Place(piece: piece, id: bits, matrix: translated)
//                        dictFromUIntToPlace[bits] = place
//                        let sp = ScoredPosition(place: place, score: score)
//                        scoredPositions.insert( sp )
//                    }
//                }
//            }
//        }
//    }
//    // convert from Set to Array, and sort it by score
//    let scoredPositionsSorted = (Array(scoredPositions)).sorted(by: { $0.score < $1.score })
//    piece.scoredPositions = scoredPositionsSorted
//    piece.rotAndTransCount = dictFromUIntToPlace.count
//    piece.allPlaces = Array(dictFromUIntToPlace.values)
//}

// array of individual solutions, each of which is an array of seven "places" where pieces place
var solutions = [Solution]()
let bitString: UInt = 0     // this is the game board(cube) in UInt format, to track occupied spots
let placesAddedInOrder = [Place]()
recursePlaySequential( bitStringAccumulation: bitString,
                       remainingPieces: pieces,
                       placesAddedInOrder: placesAddedInOrder,
                       solutions: &solutions )

for solution in solutions {
    print("FOUND ***************************************")
    let placesSequence = solution.sequenceOfPlaces
    printColorBoardFromPlaces( places: placesSequence )
    // print()
}



//for _ in 0...0 { // 100_000 {
//    // var piecesToPlace = pieces  // local copy of the array of seven pieces. This will be altered below.
//    let bitString: UInt = 0     // this is the game board(cube) in UInt format, to track occupied spots
//    let placesAddedInOrder = [UInt]()
//    let piecesAddedInOrder = [Piece]()
//    recursePlay(remainingPieces: pieces,
//                previousBitString: bitString,
//                piecesAddedInOrder: piecesAddedInOrder,
//                placesAddedInOrder: placesAddedInOrder,
//                solutions: &solutions )
//
//    if solutions.count > 0 {
//        print("FOUND *******************************************************")
//        printColorBoardFromUInts(places: solutions[0])
//        print()
//    }
//}


print("The End")




////
////  main.swift
////  CubePuzzle-test
////
////  Created by Bruce Schechter on 6/3/23.
////
//// Some terminology:
//// "piece" - An identifier of one of the seven possible pieces of the puzzle. A "piece" alone does not
////     identify the specific position of one placement of that piece.
//// "place" - A specific position in which one of the pieces is placed.  A place is specific to a piece,
////     while a piece can exist within a large number (40-10-ish) possible places.  A place corresponds
////     only to one and only one piece.
//
//// Interpretation (visually) of i, j, k (i.e., x, y, z axes)...
//// i - up/down vertically, j - identifies horizontal block, k - index horizontal within a block
//// I think of the left block as bottom and right block as top
//// So, when scoring an element, give 2 pts for left block (j==0) and 0 pts for right block (j==2)
//// -----------------------------
//// | 0 0 0 | | 0 0 0 | | 0 0 0 | i == 0
//// | 0 0 0 | | 0 0 0 | | 0 1 0 | i == 1
//// | 0 0 0 | | 0 0 0 | | 1 1 1 | i == 2
//// -----------------------------
////  j == 2    j == 1    j == 0
//// k=0 1 2   k=0 1 2   k=0 1 2
//
//
//import Foundation
//
//let zeroMatrix: [[[Int]]] = [
//    [[0, 0, 0], [0, 0, 0], [0, 0, 0]],
//    [[0, 0, 0], [0, 0, 0], [0, 0, 0]],
//    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
//]
//
////The Actual Seven pieces defined....
//// Note:  within the 3x3x3 matrix for each piece, a 0 implies empty, while the number
//// within
//
//// The only piece made of only 3 blocks, in V shape
//let p1V: [[[Int]]] = [
//    [[1, 1, 0], [0, 0, 0], [0, 0, 0]],
//    [[1, 0, 0], [0, 0, 0], [0, 0, 0]],
//    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
//]
//
//// A row of three blocks with one added below the left side.
//let p2L: [[[Int]]] = [
//    [[2, 2, 2], [0, 0, 0], [0, 0, 0]],
//    [[2, 0, 0], [0, 0, 0], [0, 0, 0]],
//    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
//]
//
//// A row of three blocks with one added below the center.
//let p3T: [[[Int]]] = [
//    [[3, 3, 3], [0, 0, 0], [0, 0, 0]],
//    [[0, 3, 0], [0, 0, 0], [0, 0, 0]],
//    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
//]
//
////Bent tetromino with block placed on outside of clockwise side.
//let p4Z: [[[Int]]] = [
//    [[4, 4, 0], [0, 0, 0], [0, 0, 0]],
//    [[0, 4, 4], [0, 0, 0], [0, 0, 0]],
//    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
//]
//
//// Unit cube placed on top of clockwise side. Chiral in 3D. (Left arm)
//// "Chiral" means there is no orientation that displays mirror-image symmetry.
//let p5A: [[[Int]]] = [
//    [[1, 1, 0], [0, 0, 0], [0, 0, 0]],
//    [[0, 1, 0], [0, 1, 0], [0, 0, 0]],
//    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
//]
//
//// Unit cube placed on top of anticlockwise side. Chiral in 3D. (Right arm)
//let p6B: [[[Int]]] = [
//    [[1, 1, 0], [1, 0, 0], [0, 0, 0]],
//    [[0, 1, 0], [0, 0, 0], [0, 0, 0]],
//    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
//]
//
//// Unit cube placed on bend. Not chiral in 3D
//let p7P: [[[Int]]] = [
//    [[1, 1, 0], [1, 0, 0], [0, 0, 0]],
//    [[1, 0, 0], [0, 0, 0], [0, 0, 0]],
//    [[0, 0, 0], [0, 0, 0], [0, 0, 0]]
//]
//
//
//class Piece {
//    var name: String
//    var ordinality: Int
//    var originalArray: [[[Int]]]
//    var originalUInt: UInt
//    var rotCount = 0                   // count of all possible rotations of the original definition array
//    var rotAndTransCount = 0           // count of all possible rotations combined with all translations
//                                       //   of those rotoations
//    var allPositionsAsUInts = [UInt]()
//    var scoredPositions = [ScoredPosition]()
//
//    init( name: String,
//          ordinality: Int,
//          originalArray: [[[Int]]],
//          originalUInt: UInt
//        )
//    {
//        self.name = name
//        self.ordinality = ordinality
//        self.originalArray = originalArray
//        self.originalUInt = originalUInt
//    }
//
//    var description: String {
//        return name
//    }
//}
//
//class Place {
//    var name: String
//    var ordinality: Int
//    var originalArray: [[[Int]]]
//    var originalUInt: UInt
//    var rotCount = 0                   // count of all possible rotations of the original definition array
//    var rotAndTransCount = 0           // count of all possible rotations combined with all translations
//                                       //   of those rotoations
//    var allPositionsAsUInts = [UInt]()
//    var scoredPositions = [ScoredPosition]()
//
//    init( name: String,
//          ordinality: Int,
//          originalArray: [[[Int]]],
//          originalUInt: UInt
//        )
//    {
//        self.name = name
//        self.ordinality = ordinality
//        self.originalArray = originalArray
//        self.originalUInt = originalUInt
//    }
//
//    var description: String {
//        return name
//    }
//}
//
//class ScoredPosition: Hashable {
//
//    static func == (lhs: ScoredPosition, rhs: ScoredPosition) -> Bool {
//        return lhs.score == rhs.score && lhs.position == rhs.position
//    }
//
//    func hash(into hasher: inout Hasher) { // use the synthesized implementation of hash(into:)
//        hasher.combine(score)
//        hasher.combine(position)
//    }
//
//    let position:   UInt
//    let score:      Int
//
//    init( position: UInt, score: Int) {
//        self.position = position
//        self.score = score
//    }
//}
//
//
//
//// **********************************************************************
//// Rotation and translation functions
//// **********************************************************************
//
//
//func rotateMatrix90Degrees(matrix: [[[Int]]]) -> [[[[Int]]]] {
//    // var rotatedMatrices: [[[Int]]] = []
//    // var rotatedMatrices: [[[[Int]]]]
//
//    var rotatedMatrices: [[[[Int]]]] = Array(repeating: Array(repeating: Array(repeating: Array(repeating: 0, count: 0), count: 0), count: 0), count: 0)
//
//    // Rotate around each axis (X, Y, Z)
//    for xRotation in 0...3 {
//        for yRotation in 0...3 {
//            for zRotation in 0...3 {
//                var rotatedMatrix = matrix
//
//                // Apply X-axis rotation
//                for _ in 0..<xRotation {
//                    rotatedMatrix = rotateXAxis(matrix: rotatedMatrix)
//                }
//
//                // Apply Y-axis rotation
//                for _ in 0..<yRotation {
//                    rotatedMatrix = rotateYAxis(matrix: rotatedMatrix)
//                }
//
//                // Apply Z-axis rotation
//                for _ in 0..<zRotation {
//                    rotatedMatrix = rotateZAxis(matrix: rotatedMatrix)
//                }
//
////                print("hello")
////                print()
//
//                rotatedMatrices.append(rotatedMatrix)
//            }
//        }
//    }
//
//    return rotatedMatrices
//}
//
//func rotateXAxis(matrix: [[[Int]]]) -> [[[Int]]] {
//    let rotatedMatrix = matrix.map { rotateLayer90Degrees(layer: $0) }
//    return rotatedMatrix
//}
//
//func rotateYAxis(matrix: [[[Int]]]) -> [[[Int]]] {
//    //    let rotatedMatrix = matrix[0].indices.map { columnIndex in
//    //        matrix.indices.map { layerIndex in
//    //            matrix[layerIndex][columnIndex]
//    //        }.reversed()
//    let rotatedMatrix = matrix[0].indices.map { columnIndex in
//        Array( matrix.indices.map { layerIndex in
//            matrix[layerIndex][columnIndex]
//        }.reversed() )
//    }
//    return rotatedMatrix
//}
//
//func rotateZAxis(matrix: [[[Int]]]) -> [[[Int]]] {
//    let rotatedMatrix = Array(matrix.reversed())
//    return rotatedMatrix
//}
//
//func rotateLayer90Degrees(layer: [[Int]]) -> [[Int]] {
//    let n = layer.count
//    var rotatedLayer: [[Int]] = Array(repeating: Array(repeating: 0, count: n), count: n)
//
//    for i in 0..<n {
//        for j in 0..<n {
//            rotatedLayer[i][j] = layer[n - 1 - j][i]
//        }
//    }
//
//    return rotatedLayer
//}
//
//func translateMatrix(from m: [[[Int]]], deltaI di: Int,
//                     deltaJ dj: Int, deltaK dk: Int) -> [[[Int]]]! {
//    var m2 = zeroMatrix // array is struct, so this makes a local copy
//
//    for i in 0..<m.count {
//        for j in 0..<m[i].count {
//            for k in 0..<m[i][j].count {
//                if m[i][j][k] != 0 {
//                    let (i2, j2, k2) = (i + di, j + dj, k + dk)
//                    if i2 > 2 || i2 < 0 || j2 > 2 || j2 < 0 || k2 > 2 || k2 < 0 {
//                        return nil
//                    }
//                    m2[i2][j2][k2] = m[i][j][k]
//                }
//            }
//        }
//    }
//
//    return m2
//}
//
//// **********************************************************************
//// Other utility functions
//// **********************************************************************
//
//func arrayToString(from array: [[[Int]]]) -> String {
//    var s = ""
//
//    // Interpretation (visually) of i, j, k...
//    // i - up/down vertically, j - identifies horizontal block, k - index horizontal within a block
//    // I think of the left block as bottom and right block as top
//    // So, when scoring an element, give 2 pts for left block (j==0) and 0 pts for right block (j==2)
//    for i in 0..<array.count {
//        for j in 0..<array[i].count {
//            s += "| "
//            for k in 0..<array[i][j].count {
//                s += ( array[i][j][k] != 0 ? "1" : "0" ) + " "
//            }
//            s += "| "
//        }
//        s += "\n"
//    }
//    return s + "\n----------------------------------------------"
//}
//
//func compressToUInt(from array: [[[Int]]]) -> UInt {
//    var result: UInt = 0
//    var bit: UInt = 1
//
//    for i in 0..<array.count {
//        for j in 0..<array[i].count {
//            for k in 0..<array[i][j].count {
//                if array[i][j][k] != 0 {
//                    result |= bit
//                }
//                bit <<= 1
//            }
//        }
//    }
//
//    return result
//}
//
//// This helper function gives us a means of creating a single, unique identifier (type Decimal) for any given solution.
//// Each element of the m matrix must be the ordinality of the piece that resides there.
//// todo
//// - each element of the m matrix must be the ordinality of the piece that resides there
//func encodeSolutionAsDecimal(from solutions: [UInt]) -> Decimal {
//    var result: Decimal = 0
//    var powerOfTen: Decimal = 1
//    var m = Array(repeating: Array(repeating: Array(repeating: 0, count: 3), count: 3), count: 3)
//
//    for solutionUInt in solutions {
//        let pieceMatrix = expandToArray(from: solutionUInt)
//        for i in 0..<m.count {
//            for j in 0..<m[i].count {
//                for k in 0..<m[i][j].count {
//                    if pieceMatrix[i][j][k] > 0 {
//                        m[i][j][k] = dictFromBitsToArray[solutionUInt]
//                    }
//                }
//            }
//        }
//    }
//
//    return result
//}
//
//
//
//// Low score for left/bottom level, high score for right/top level
//// Since we build from bottom to top, we priortize positions with lower score.
//func scoreOnJAxis(from m: [[[Int]]]) -> Int {
//    var score: Int = 0
//
//    for i in 0..<m.count {
//        for j in 0..<m[i].count {
//            for k in 0..<m[i][j].count {
//                let value = m[i][j][k]
//                if  value != 0 {
//                    score += j * value
//                }
//            }
//        }
//    }
//    return score
//}
//
//func expandToArray(from uint: UInt) -> [[[Int]]] {
//    var result = [[[Int]]]()
//    var bit: UInt = 1
//
//    for _ in 0..<3 {
//        var inner1 = [[Int]]()
//        for _ in 0..<3 {
//            var inner2 = [Int]()
//            for _ in 0..<3 {
//                if (uint & bit) != 0 {
//                    inner2.append(1)
//                } else {
//                    inner2.append(0)
//                }
//                bit <<= 1
//            }
//            inner1.append(inner2)
//        }
//        result.append(inner1)
//    }
//
//    return result
//}
//
//func printTheSevenPieces() {
//    var s = arrayToString(from: p1V)
//    print("piece 1, V")
//    print(s)
//
//    s = arrayToString(from: p2L)
//    print("piece 2, L")
//    print(s)
//
//    s = arrayToString(from: p3T)
//    print("piece 3, T")
//    print(s)
//
//    s = arrayToString(from: p4Z)
//    print("piece 4, z")
//    print(s)
//
//    s = arrayToString(from: p5A)
//    print("piece 5, A")
//    print(s)
//
//    s = arrayToString(from: p6B)
//    print("piece 6, B")
//    print(s)
//
//    s = arrayToString(from: p7P)
//    print("piece 7, P")
//    print(s)
//}
//
//func printSequencialColorBoards(places: [UInt]) {
//    for n in 1...places.count {
//        let firstNPlaces = Array( places.prefix(n) )
//
//        print("-------------------------------------------------------")
//        print("place #\(n)")
//        let tempArrayOfOne = [places[n-1]]
//        printColorBoardFromUInts(places: tempArrayOfOne)
//
//        print("Game board, up to this point")
//        printColorBoardFromUInts(places: firstNPlaces)
//    }
//    print("-------------------------------------------------------")
//
//}
//
//func printColorBoardFromUInts(places: [UInt]) {
//    let chars = Array("🔴🔶🟡🟩🔵💜♠️")
//    var m = Array(repeating: Array(repeating: Array(repeating: "⚪️", count: 3), count: 3), count: 3)
//    var s = ""
//
//    for (index, placeUInt) in places.enumerated() {
//        let placeArray = expandToArray(from: placeUInt)
//        for i in 0..<m.count {
//            for j in 0..<m[i].count {
//                for k in 0..<m[i][j].count {
//                    // s += ( placeArray[i][j][k] != 0 ? String(chars[index]) : "ᐧ" ) + " "
//                    if placeArray[i][j][k] == 1 {
//                        m[i][j][k] = String(chars[index])
//                    }
//                }
//            }
//        }
//    }
//
//    for i in 0..<m.count {
//        for j in 0..<m[i].count {
//            s += "| "
//            for k in 0..<m[i][j].count {
//                s += m[i][j][k] + " "
//            }
//            s += "| "
//        }
//        s += "\n"
//    }
//    s += "\n----------------------------------------------"
//    print(s)
//
//}
//
//    func getPieces() -> [Piece] {    // ( [Piece], [[[[Int]]]], [UInt] ) {
////    var piecesAsUInts = [UInt]()
////    piecesAsUInts.append(compressToUInt(from: p1V))
////    piecesAsUInts.append(compressToUInt(from: p2L))
////    piecesAsUInts.append(compressToUInt(from: p3T))
////    piecesAsUInts.append(compressToUInt(from: p4Z))
////    piecesAsUInts.append(compressToUInt(from: p5A))
////    piecesAsUInts.append(compressToUInt(from: p6B))
////    piecesAsUInts.append(compressToUInt(from: p7P))
////
////    var piecesAsArray = [[[[Int]]]]()
////    piecesAsArray.append(p1V)
////    piecesAsArray.append(p2L)
////    piecesAsArray.append(p3T)
////    piecesAsArray.append(p4Z)
////    piecesAsArray.append(p5A)
////    piecesAsArray.append(p6B)
////    piecesAsArray.append(p7P)
//
//    var pieces = [Piece]()
//    pieces.append(Piece(name: "p1V", ordinality: 1, originalArray: p1V, originalUInt: compressToUInt(from: p1V)))
//    pieces.append(Piece(name: "p2L", ordinality: 2, originalArray: p2L, originalUInt: compressToUInt(from: p2L)))
//    pieces.append(Piece(name: "p3T", ordinality: 3, originalArray: p3T, originalUInt: compressToUInt(from: p3T)))
//    pieces.append(Piece(name: "p4Z", ordinality: 4, originalArray: p4Z, originalUInt: compressToUInt(from: p4Z)))
//    pieces.append(Piece(name: "p5A", ordinality: 5, originalArray: p5A, originalUInt: compressToUInt(from: p5A)))
//    pieces.append(Piece(name: "p6B", ordinality: 6, originalArray: p6B, originalUInt: compressToUInt(from: p6B)))
//    pieces.append(Piece(name: "p7P", ordinality: 7, originalArray: p7P, originalUInt: compressToUInt(from: p7P)))
//    return pieces
//}
//
//// Some terminology:
//// "pieces" are generic shapes of each of the seven possible pieces of the puzzle.
//// "places"...  each piece can be placed in any of many different places.  So, "places" refers to all
////   possible locations of each of the pieces. But a specific "place" is tied specifically to one "piece".
//func recursePlay( remainingPieces: [Piece],
//                  previousBitString: UInt,
//                  piecesAddedInOrder: [Piece],
//                  placesAddedInOrder: [UInt],
//                  solutions: inout [[UInt]] ) {
//    var remainingPiecesLocal = remainingPieces // keep a local copy on local stack, and not affect the caller
//    var bitString = previousBitString       // local copy, to allow addional bits to be added here
//    var piecesAddedInOrderNew = piecesAddedInOrder
//    var placesAddedInOrderNew = placesAddedInOrder
//
//    // Grab a random (remaining, un-pplayed) piece...
//    // if only one remains, then use it.  If >1, then pick a random element
//    let upperBound = remainingPiecesLocal.count - 1
//    let i = ( upperBound == 0 ) ? 0 : Int.random(in: 0..<upperBound)
//    let piece: Piece = remainingPiecesLocal.remove(at: i)  // remove and return that piece from the collection
//    var scoredPositions = piece.scoredPositions // local copy, so we can remove/test them one by one
//    // var winFound = false
//    while scoredPositions.count > 0 {
//        let upperBound = scoredPositions.count - 1
//        // if only one remains, then use it.  If >1, then pick a random element
//        let j = scoredPositions.count == 1 ? 0 : Int.random(in: 0..<upperBound)
//
//        let position = (scoredPositions.remove(at: j)).position  // remove and return that piece from the collection
//        if position & bitString == 0 {
//            bitString = bitString | position
//            placesAddedInOrderNew.append( position )
//            piecesAddedInOrderNew.append( piece )
//            print("##########################################")
//            print("State of the board")
//            print("Latest piece played: \(piece.name), play #\(placesAddedInOrderNew.count)")
//
//            print("Remaining pieces, yet to be played:")
//            for p in remainingPiecesLocal { print(p.name) }
//
//            print("Played pieces:")
//            for p in piecesAddedInOrderNew { print(p.name) }
//
//            printColorBoardFromUInts(places: placesAddedInOrderNew)
//            if placesAddedInOrderNew.count == 7 {  // success!  We found a winning solution
//                solutions.append(placesAddedInOrderNew)
//                printSequencialColorBoards(places: placesAddedInOrderNew)
//                return
//            } else {
//                recursePlay(remainingPieces: remainingPiecesLocal,
//                            previousBitString: bitString,
//                            piecesAddedInOrder: piecesAddedInOrderNew,
//                            placesAddedInOrder: placesAddedInOrderNew,
//                            solutions: &solutions)
//            }
//        }
//        print()
//
//    }
//    return
//}
//
//
//
//func recursePlaySequential( bitString: UInt,
//                            remainingPieces: [Piece],
//                            piecesAddedInOrderPiece: [Piece],
//                            placesAddedInOrderUInt: [UInt],
//                            solutions: inout [[UInt]] ) {
//
//
//    // chose one of the remaining pieces, and explore all possible positions where it can be placed
//    let upperBoundOfPieces = remainingPieces.count - 1
//    for indexIntoPieces in 0...upperBoundOfPieces {
//        var remainingPiecesNew = remainingPieces // keep a local copy on local stack, in prep for next recursive call
//        let piece: Piece = remainingPiecesNew.remove(at: indexIntoPieces)  // remove and return the target piece
//        let positions = piece.allPositionsAsUInts
//        let scoredPositions = piece.scoredPositions
//
//        let upperBoundOfPositions = positions.count - 1
//        for indexIntoPositions in 0...upperBoundOfPositions {
//            let position = positions[indexIntoPositions]
//            if position & bitString == 0 {
//
//                let bitStringNew = bitString | position  // local copy on the stack
//                var piecesAddedInOrderPieceNew = piecesAddedInOrderPiece
//                var placesAddedInOrderUIntNew = placesAddedInOrderUInt
//
//                placesAddedInOrderUIntNew.append( position )
//                piecesAddedInOrderPieceNew.append( piece )
////                printForDebug(piece, placesAddedInOrderNew, remainingPiecesNew, piecesAddedInOrderNew)
////                printColorBoardFromUInts(places: placesAddedInOrderNew)
//
//                if piecesAddedInOrderPieceNew.count <= 3 {
//                    let s = piecesAddedInOrderPieceNew.map { String($0.name) + " " }.joined()
//                    print("Status: \(s), count of solutions: \(solutions.count)")
//                }
//
//
//                if placesAddedInOrderUIntNew.count == 7 {  // success!  We found a winning solution
//                    solutions.append(placesAddedInOrderUIntNew)
//                    // printSequencialColorBoards(places: placesAddedInOrderNew)
//                    // printColorBoardFromUInts(places: placesAddedInOrderNew)
//                    return
//                }
//
//                recursePlaySequential(bitString: bitStringNew,
//                                      remainingPieces: remainingPiecesNew,
//                                      piecesAddedInOrderPiece: piecesAddedInOrderPieceNew,
//                                      placesAddedInOrderUInt: placesAddedInOrderUIntNew,
//                                      solutions: &solutions)
//            }
//        }
//    }
//    return
//}
//
//
//fileprivate func printForDebug(_ piece: Piece, _ placesAddedInOrderNew: [UInt], _ remainingPiecesLocal: [Piece], _ piecesAddedInOrderNew: [Piece]) {
//    print("##########################################")
//    print("State of the board")
//    print("Latest piece played: \(piece.name), play #\(placesAddedInOrderNew.count)")
//
//    print("Remaining pieces, yet to be played:")
//    for p in remainingPiecesLocal { print(p.name) }
//
//    print("Played pieces:")
//    for p in piecesAddedInOrderNew { print(p.name) }
//}
//
//
//
//// **********************************************************************
//// Real work here
//// **********************************************************************
//
////printTheSevenPieces()
////print()
//
//let pieces = getPieces()
//
//let rotatedMatrices = rotateMatrix90Degrees(matrix: p3T)
//var dictFromBitsToArray = [ UInt : [[[Int]]] ]()
////for m in rotatedMatrices {
////    let bits = compressToUInt(from: m)
////    dictFromBitsToArray[bits] = m
////}
//
//for piece in pieces {
//    let rotatedMatrices = rotateMatrix90Degrees(matrix: piece.originalArray)
//    // var dictFromBitsToArray = [ UInt : [[[Int]]] ]()
//    for m in rotatedMatrices {
//        let bits = compressToUInt(from: m)
//        dictFromBitsToArray[bits] = m
//    }
//
//    piece.rotCount = dictFromBitsToArray.count
//    var scoredPositions: Set<ScoredPosition> = []  // UInt: position, score: closeness to bottom level
//    for array in dictFromBitsToArray.values {
//        for i in -2...2 {
//            for j in -2...2 {
//                for k in -2...2 {
//                    if let translated = translateMatrix(from: array, deltaI: i, deltaJ: j, deltaK: k) {
//                        let bits = compressToUInt(from: translated)
//                        dictFromBitsToArray[bits] = translated
//                        let score = scoreOnJAxis(from: translated)
//                        let sp = ScoredPosition(position: bits, score: score)
//                        scoredPositions.insert( sp )
//                    }
//                }
//            }
//        }
//    }
//
//    // convert from Set to Array, and sort it by score
//    let scoredPositionsSorted = (Array(scoredPositions)).sorted(by: { $0.score < $1.score })
//    piece.scoredPositions = scoredPositionsSorted
//    piece.rotAndTransCount = dictFromBitsToArray.count
//    piece.allPositionsAsUInts = Array(dictFromBitsToArray.keys)
//}
//
//// array of individual solutions, each of which is an array of seven "places" where pieces place
//var solutions = [[UInt]]()
//
//let bitString: UInt = 0     // this is the game board(cube) in UInt format, to track occupied spots
//let placesAddedInOrder = [UInt]()
//let piecesAddedInOrder = [Piece]()
//recursePlaySequential( bitString: bitString,
//                       remainingPieces: pieces,
//                       piecesAddedInOrderPiece: piecesAddedInOrder,
//                       placesAddedInOrderUInt: placesAddedInOrder,
//                       solutions: &solutions )
//
//for solution in solutions {
//    print("FOUND ***************************************")
//    printColorBoardFromUInts(places: solution)
//    // print()
//}
//
//
//
////for _ in 0...0 { // 100_000 {
////    // var piecesToPlace = pieces  // local copy of the array of seven pieces. This will be altered below.
////    let bitString: UInt = 0     // this is the game board(cube) in UInt format, to track occupied spots
////    let placesAddedInOrder = [UInt]()
////    let piecesAddedInOrder = [Piece]()
////    recursePlay(remainingPieces: pieces,
////                previousBitString: bitString,
////                piecesAddedInOrder: piecesAddedInOrder,
////                placesAddedInOrder: placesAddedInOrder,
////                solutions: &solutions )
////
////    if solutions.count > 0 {
////        print("FOUND *******************************************************")
////        printColorBoardFromUInts(places: solutions[0])
////        print()
////    }
////}
//
//
//print("The End")


//for _ in 0...10_000 {
//    var piecesToPlace = pieces  // local copy of the array of seven pieces
//    var bitString: UInt = 0 // this is the game board(cube) into which we'll insert each piece
//    for _ in 0...6 {  // place each of the seven pieces in random order and position
//        let i = Int.random(in: 0..<(piecesToPlace.count - 1))
//        let piece = piecesToPlace.remove(at: i)  // remove and return that piece from the collection
//        let places = piece.scoredPositions  // local copy, all possible positions wher "piece" can be placed
//        for position in places {
//            if position.position & bitString == 0 {
//                bitString = bitString | position.position
//
//                let mPosition = expandToArray(from: position.position)
//                let mBoard    = expandToArray(from: bitString)
//
//                print("##########################################")
//                print("latest piece added")
//                print(arrayToString(from: mPosition))
//                print("State of the board")
//                print(arrayToString(from: mBoard))
//
//                break
//            }
//        }
//
//    }
//}

//print("7, P")
//print( arrayToString(from: p7P))
//print("---------------")
//if let t = translateMatrix(from: p7P, deltaI: 1, deltaJ: 1, deltaK: 1)
//{
//    let s = arrayToString(from: t)
//    print(s)
//} else {
//    print("translate failed")
//}

//for (index, piece) in piecesAsArrays.enumerated() {
//    let rotatedMatrices = rotateMatrix90Degrees(matrix: piece)
//    var dictFromBitsToArray = [ UInt : [[[Int]]] ]()
//    for m in rotatedMatrices {
//        let bits = compressToUInt(from: m)
//        dictFromBitsToArray[bits] = m
//    }
//    print(index)
//}

//print("Examine the piece: 7, P...")
//print()
//let bits = compressToUInt(from: p7P)
//let binaryString = String(bits, radix: 2)
//print(binaryString)
//print()
//
//let m = expandToArray(from: bits)
//print(arrayToString(from: m))

//let rotatedMatrices = rotateMatrix90Degrees(matrix: matrix00)
//
// Print the rotated matrices
//for (index, matrix) in rotatedMatrices.enumerated() {
//    print("Rotation \(index + 1):")
//    for layer in matrix {
//        print(layer)
//    }
//    print("--------------------")
//}






//for _ in 0...10_000 {
//    var piecesToPlace = pieces  // local copy of the array of seven pieces
//    var bitString: UInt = 0 // this is the game board(cube) into which we'll insert each piece
//    for _ in 0...6 {  // place each of the seven pieces in random order and position
//        let i = Int.random(in: 0..<(piecesToPlace.count - 1))
//        let piece = piecesToPlace.remove(at: i)  // remove and return that piece from the collection
//        let places = piece.scoredPositions  // local copy, all possible positions wher "piece" can be placed
//        for position in places {
//            if position.position & bitString == 0 {
//                bitString = bitString | position.position
//
//                let mPosition = expandToArray(from: position.position)
//                let mBoard    = expandToArray(from: bitString)
//
//                print("##########################################")
//                print("latest piece added")
//                print(arrayToString(from: mPosition))
//                print("State of the board")
//                print(arrayToString(from: mBoard))
//
//                break
//            }
//        }
//
//    }
//}

//print("7, P")
//print( arrayToString(from: p7P))
//print("---------------")
//if let t = translateMatrix(from: p7P, deltaI: 1, deltaJ: 1, deltaK: 1)
//{
//    let s = arrayToString(from: t)
//    print(s)
//} else {
//    print("translate failed")
//}

//for (index, piece) in piecesAsArrays.enumerated() {
//    let rotatedMatrices = rotateMatrix90Degrees(matrix: piece)
//    var dictFromBitsToArray = [ UInt : [[[Int]]] ]()
//    for m in rotatedMatrices {
//        let bits = compressToUInt(from: m)
//        dictFromBitsToArray[bits] = m
//    }
//    print(index)
//}

//print("Examine the piece: 7, P...")
//print()
//let bits = compressToUInt(from: p7P)
//let binaryString = String(bits, radix: 2)
//print(binaryString)
//print()
//
//let m = expandToArray(from: bits)
//print(arrayToString(from: m))

//let rotatedMatrices = rotateMatrix90Degrees(matrix: matrix00)
//
// Print the rotated matrices
//for (index, matrix) in rotatedMatrices.enumerated() {
//    print("Rotation \(index + 1):")
//    for layer in matrix {
//        print(layer)
//    }
//    print("--------------------")
//}


