//
//  main.swift
//  CubePuzzle-test
//
//  Created by Bruce Schechter on 6/3/23.
//
// Some terminology:
// "piece" - An identifier of one of the seven possible pieces of the puzzle. A "piece" alone does not
//     identify the specific placement ("place") of that piece in a specific puzzle attempt or solution.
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
    var scoredPlaces = [ScoredPlace]()
    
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

class ScoredPlace: Hashable {
    let place:      Place
    let score:      Int
    
    init( place: Place, score: Int) {
        self.place = place
        self.score = score
    }
    
    static func == (lhs: ScoredPlace, rhs: ScoredPlace) -> Bool {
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

// generate a collection of all possible rotation of the input matrix
func rotateMatrix90Degrees(matrix: [[[Int]]]) -> [[[[Int]]]] {
    var rotatedMatrices = [[[[Int]]]]() //  think of this as an array of 3x3x3 matricies
    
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
                
                // 23-06-13, because I know that I am missing some (?) specific rotation combinations
                //   I'm trying this intuitive but un-proven variation.  All the following lines within this level
                //   of indentation are added by bruce
                
                // Apply X-axis rotation
                for _ in 0..<yRotation {
                    rotatedMatrix = rotateXAxis(matrix: rotatedMatrix)
                }
                
                // Apply Y-axis rotation
                for _ in 0..<zRotation {
                    rotatedMatrix = rotateYAxis(matrix: rotatedMatrix)
                }
                
                // Apply Z-axis rotation
                for _ in 0..<xRotation {
                    rotatedMatrix = rotateZAxis(matrix: rotatedMatrix)
                }
                
                rotatedMatrices.append(rotatedMatrix)
                
                // Apply X-axis rotation
                for _ in 0..<zRotation {
                    rotatedMatrix = rotateXAxis(matrix: rotatedMatrix)
                }
                
                // Apply Y-axis rotation
                for _ in 0..<xRotation {
                    rotatedMatrix = rotateYAxis(matrix: rotatedMatrix)
                }
                
                // Apply Z-axis rotation
                for _ in 0..<yRotation {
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

func getPieces() -> [Piece] {    // ( [Piece], [[[[Int]]]], [UInt] ) {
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
        let placeMatrix = place.matrix  // expandToArray(from: place.id)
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

// This helper function gives us a means of creating a single, unique identifier (type Decimal),
//   given a matrix fully populated with places (i.e., a winning solution)
func encodeMatrixAsDecimal(from solutionMatrix: [[[Int]]], showErr: Bool = true) -> Decimal {
    var result: Decimal = 0
    var powerOfTen: Decimal = 1
    for i in 0..<solutionMatrix.count {
        for j in 0..<solutionMatrix[i].count {
            for k in 0..<solutionMatrix[i][j].count {
                let value = solutionMatrix[i][j][k]
                // debug
                if showErr {
                    if ( value == 0 ) || ( value > 7 ) {
                        print("Houston Problem!!! in encodePlaceSequenceAsDecimal() !!!  #49268")
                    }
                }
                result += Decimal(value) * powerOfTen
                powerOfTen *= Decimal(10)
            }
        }
    }
    return result
}

// This helper function gives us a means of creating a single, unique identifier (type Decimal) for
//   any given sequence of places that completes the puzzle.
// Example, for intuition of how to read an ecoded value:
// id: 2 000 000 222
// | 🔶 🔶 🔶 | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
// | 🔶 ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
// | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
// So, reading a Decimal value, from lowest order digit (right) toward higher (toward left)
//    1  2  3      4  5  6       7  8  9
// | 🔶 🔶 🔶 | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
//   10 11 11
// | 🔶 ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
//   18  19 20
// | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
// id: 700 000 000 770 700 000
// | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ♠️ | | ⚪️ ♠️ ♠️ |
// | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ♠️ |
// | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |

func encodePlaceSequenceAsDecimal(from places: [Place], showErr: Bool = true) -> Decimal {
    let solutionMatrix = expandPlaceSequenceToFullArray( from: places )
    let result = encodeMatrixAsDecimal( from: solutionMatrix, showErr: showErr )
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
    s += "\n------------------------------------"
    print(s)
    
}


func recursePlaySequential( bitStringAccumulation: UInt,
                            remainingPieces: [Piece],
                            placesAddedInOrder: [Place],
                            solutions: inout [Decimal : Solution] ) {
    // debug
    var messageNew: String = ""
    var messagePrev: String = ""
    
    // chose one of the remaining pieces, and explore all possible positions where it can be placed
    let upperBoundOfPieces = remainingPieces.count - 1
    for indexIntoPieces in 0...upperBoundOfPieces {
        var remainingPiecesNew = remainingPieces // keep a local copy on local stack, in prep for next call
        let piece: Piece = remainingPiecesNew.remove(at: indexIntoPieces)  // remove and return the target piece
        let scoredPlaces = piece.scoredPlaces
        // let places = scoredPlaces.map { $0.place } // BRUCE, beware, the .map() function may not retain odering, which is very important
        var places = [Place]()
        for sp in scoredPlaces { places.append( sp.place ) }
        let upperBoundOfPlaces = places.count - 1
        for indexIntoPositions in 0...upperBoundOfPlaces {
            let place = places[indexIntoPositions]
            let placeBitString = place.id
            if placeBitString & bitStringAccumulation == 0 {
                
                // debug
//                print("bitStringAccumulation: " + String(bitStringAccumulation, radix: 2) )
//                print("placeBitString:        " + String(placeBitString,        radix: 2) )
                
                let bitStringNew = placeBitString | bitStringAccumulation  // local copy on the stack
                var placesAddedInOrderNew = placesAddedInOrder
                placesAddedInOrderNew.append( place )
//                printForDebug(piece, placesAddedInOrderNew, remainingPiecesNew, piecesAddedInOrderNew)
//                printColorBoardFromUInts(places: placesAddedInOrderNew)
                
                // debug - check for duplicates, which should NEVER happen
                if (Set(placesAddedInOrderNew)).count != placesAddedInOrderNew.count {
                    print("Houston Problem!!  DUPLICATES!!  9348")
                }
                
                // debug
                if placesAddedInOrderNew.count <= 2 {
                    let s = placesAddedInOrderNew.map { String($0.piece.name) + " " }.joined()
                    messageNew = "Status: \(s), count of solutions: \(solutions.count)"
                    if messageNew != messagePrev { print( messageNew ) }
                    messagePrev = messageNew
                }
                
                if placesAddedInOrderNew.count == 7 {  // success!  We found a winning solution
                    let decimalId = encodePlaceSequenceAsDecimal( from: placesAddedInOrderNew )
                    // debug
//                    print("id: \(decimalId)")
//                    printColorBoardFromPlaces(places: placesAddedInOrderNew)
//                    let tempPlace = placesAddedInOrderNew[6]
//                    var tempPlaces = [Place]()
//                    tempPlaces.append(tempPlace)
//                    let idx = encodePlaceSequenceAsDecimal( from: tempPlaces )
//                    print("id: \(idx)")
//                    printColorBoardFromPlaces(places: tempPlaces)
                    
                    // if nil below, then we've already found this exact solution
                    if solutions[decimalId] != nil {
                        return
                    } else {
                        // No we'll see if we've found same solution, but in the form of a rotation
                        let fullSolutionMatrix = expandPlaceSequenceToFullArray( from: placesAddedInOrderNew )
                        let allPossibleRotations = rotateMatrix90Degrees( matrix: fullSolutionMatrix )
                        for rotatedMatrix in allPossibleRotations {
                            let decimalId = encodeMatrixAsDecimal( from: rotatedMatrix )
                            // Simply return from this function call if this solution (rotated) was already found
                            if solutions[decimalId] != nil { return }
                        }
                    }
                    // So, the is a unique, new solution.  So we'll add it to our collection in "solutions"
                    let solution = Solution( sequenceOfPlaces: placesAddedInOrderNew, id: decimalId )
                    solutions[decimalId] = solution
                    print("id: \(decimalId)")
                    printColorBoardFromPlaces(places: placesAddedInOrderNew)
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
    for piece in pieces {
        // the purpose of the dict structure is to assure uniqueness of each Place (due to its unique UInt code)
        var dictFromUIntToPlace = [ UInt : Place ]()
        let rotatedMatrices = rotateMatrix90Degrees(matrix: piece.originalArray)
        for m in rotatedMatrices {
            let bits = compressToUInt(from: m)
            let place = Place(piece: piece, id: bits, matrix: m)
            dictFromUIntToPlace[bits] = place
        }
        
        piece.rotCount = dictFromUIntToPlace.count
        var scoredPositions: Set<ScoredPlace> = []  // UInt: place, score: closeness to bottom level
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
                            let sp = ScoredPlace(place: place, score: score)
                            scoredPositions.insert( sp )
                        }
                    }
                }
            }
        }
        // convert from Set to Array, and sort it by score
        let scoredPositionsSorted = (Array(scoredPositions)).sorted(by: { $0.score < $1.score })
        piece.scoredPlaces = scoredPositionsSorted
        piece.rotAndTransCount = dictFromUIntToPlace.count
        piece.allPlaces = Array(dictFromUIntToPlace.values)
    }
}

func forDebugShowDataStructureBasics( pieces: [Piece] ) {
    // var place: Place
    let max = 30
    for piece in pieces {
        var count = 0
        let scoredPlaces = piece.scoredPlaces
        for sp in scoredPlaces {
            var places = [Place]() // strange perhaps, as there is only one place, but it's because encodePlaceSequenceAsDecimal() needs an array
            places.append( sp.place )
            var idx: Decimal
            idx = encodePlaceSequenceAsDecimal( from: places, showErr: false )
            print("\(String(piece.description)), index: \(count), UInt: \(sp.place.id)")
            print("idDecimal: \(idx)")
            printColorBoardFromPlaces( places: places )
            count += 1
            if count >= max { break }
        }
    }
    
//    count = 0
//    for p in p2LscoredPlaces {
//        var places = [Place]()
//        places.append( p.place )
//        var idx: Decimal
//        idx = encodePlaceSequenceAsDecimal( from: places, showErr: false )
//        print("p2L, index: \(count), id: \(idx)")
//        printColorBoardFromPlaces( places: places )
//        count += 1
//        if count >= max { break }
//    }
}


// **********************************************************************
// Real work here
// **********************************************************************

//printTheSevenPieces()
//print()

var pieces = getPieces()
initializeDataStructures( &pieces )

// array of individual solutions, each of which is an array of seven "places" where pieces place
var solutions = [Decimal : Solution]()
var bitString: UInt = 0     // this is the game board(cube) in UInt format, to track occupied spots
var placesAddedInOrder = [Place]()


// debug
var place: Place



// debug
let p1VPiece = pieces[0]
let p2LPiece = pieces[1]
//let p1VscoredPlaces = p1VPiece.scoredPlaces
//let p2LscoredPlaces = p2LPiece.scoredPlaces
forDebugShowDataStructureBasics( pieces: [p1VPiece, p2LPiece] )


// debug - we'll pre-polulate the first two pieces/places
// ------------------------------------
// p1V, index: 13, id: 10000000011
// | 🔴 🔴 ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
// | ⚪️ 🔴 ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
// | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
// ------------------------------------
// p2L, index: 5, id: 222000000002000000000
// | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
// | 🔶 ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |
// | 🔶 🔶 🔶 | | ⚪️ ⚪️ ⚪️ | | ⚪️ ⚪️ ⚪️ |



var idx: Decimal
var index: Int
//****************** 1111111 ************************
index = 13
place = p1VPiece.scoredPlaces[index].place
placesAddedInOrder.append( place )
bitString = bitString | place.id
print(String(bitString, radix: 2))

idx = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
print("\(String(p1VPiece.description)), index: \(index), UInt: \(place.id)")
print("idDecimal: \(idx)")
printColorBoardFromPlaces( places: placesAddedInOrder )

//******************* 222222 ***********************
index = 5
place = p2LPiece.scoredPlaces[index].place
placesAddedInOrder.append( place )
bitString = bitString | place.id
print(String(bitString, radix: 2))

idx = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
print("\(String(p2LPiece.description)), index: \(index), UInt: \(place.id)")
print("idDecimal: \(idx)")
printColorBoardFromPlaces( places: placesAddedInOrder )

//******************* done ***********************

pieces.remove(at: 0)
pieces.remove(at: 0)
print("pieces remaining, before calling recursive func")
for p in pieces { print( p.description ) }


recursePlaySequential( bitStringAccumulation: bitString,
                       remainingPieces: pieces,
                       placesAddedInOrder: placesAddedInOrder,
                       solutions: &solutions )

for (decimalId, solution) in solutions {
    print("FOUND ***************************************")
    let placesSequence = solution.sequenceOfPlaces
    print("id: \(decimalId)")
    printColorBoardFromPlaces( places: placesSequence )
    // print()
}

print("The End")
