//
//  main.swift
//  CubePuzzle-test
//  See "Soma Cube Puzzle - solution via Swift" in Roam Research
//
//  Created by Bruce Schechter on 6/3/23.
//
// Big issues to be addressed
// - convert the main algorithm from syncronous to async operation
// - add back in, the Solutions actor, to collect all successful solutions
// - remove all the "debug" and "todo"
// - optimize until there are exactly 240 solutions. I hope!!!!
//
// Some terminology:
// "piece" - An identifier of one of the seven possible pieces of the puzzle. A "piece" alone does not
//     identify the specific placement ("place") of that piece in a specific puzzle attempt or solution.
// "place" - A specific position in which one of the pieces is placed.  A place is specific to a piece,
//     while a piece can exist within a large number (40-10-ish) possible places.
//     A place corresponds to only to one and only one piece.
// "solution" - A "solution" is simply a solution to the puzzle.
//     It contains (1) an array of Places,
//     in order of placement. (In the end, order of placement
//     need not matter.  But some orchestrations may optimmize to build from
//     bottom to top (as humans
//     would do with physical blocks) in which case order matters.
//     It also contains (2) an "idDecimalString", defined below
// "idDecimalString" - A Decimal integer, 27 (=3*3*3) digits in length,
//     as a unique identifier of each
//     of all possible solutions (but independent of ordering of placement of pieces).
//
// Interpretation (visually) of i, j, k (i.e., x, y, z axes)...
// j - up/down vertically, think z axis
// k - identifies vertical plane, think x axis
// i - index of horizontal plane, think y axis
// I think of the left block as bottom and right block as top
// So, when scoring an element, give 2 pts for left block (j==0) and 0 pts for right block (j==2) - Not sure if this sentance is accurate as of 23-07-29
// -----------------------------
// | 0 0 0 | | 0 0 0 | | 0 0 0 | i == 0
// | 0 0 0 | | 0 0 0 | | 0 1 0 | i == 1
// | 0 0 0 | | 0 0 0 | | 1 1 1 | i == 2
// -----------------------------
//  j == 0    j == 1    j == 2
// k=0 1 2   k=0 1 2   k=0 1 2


import Foundation

let emojiChars = Array("-🔴🔶🟡🟩🔵💜♠️")  // we need no zero'th element, so the "-" is just a placeholder

// debug
// var totalSolutionCount = 0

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
    var name:           String
    var ordinality:     Int            // p1V ordinality is 1, p2L ordinality is 2, etc
    var emoji:          String         // a specific color emoji
    var originalMatrix: [[[Int]]]
    // var originalIDBitString: UInt      // Probably never used.  Could remove.
    var places =        [Place]()      // all possible placement orientations of this Piece
    
    // These following two are not critical to function, but more for curiosity
    var rotCount = 0                   // count of all possible rotations of the original definition array
    var rotAndTransCount = 0           // count of all possible rotations combined with all translations
                                       //   of those rotoations

    init( name: String,
          ordinality: Int,
          originalArray: [[[Int]]],
          originalUInt: UInt
        )
    {
        self.name = name
        self.ordinality = ordinality
        self.emoji = String( emojiChars[ordinality] )
        self.originalMatrix = originalArray
        // self.originalIDBitString = originalUInt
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

class Place: Equatable, Hashable {
    var piece:          Piece
    var IDBitString:    UInt
    var matrix:         [[[Int]]]
    var score:          Double = Double( -1 )
    
    init( piece:            Piece,
          idBitString:      UInt,
          matrix:           [[[Int]]]
        )
    {
        self.piece =        piece
        self.IDBitString =  idBitString
        self.matrix =       matrix
    }
    
    
    static func == (lhs: Place, rhs: Place) -> Bool {
        return ( lhs.piece == rhs.piece ) && ( lhs.IDBitString == rhs.IDBitString )
    }
  
    func hash(into hasher: inout Hasher) { // use the synthesized implementation of hash(into:)
        hasher.combine(piece)
        hasher.combine(IDBitString)
    }
    
    var description: String {
        return "Piece(\(piece.emoji)), Place ID: \(String(IDBitString, radix: 2))"
    }
}

// A solution is a sequence of places (placements) that leads to a completed puzzle.
// Each has a unique id.  Each time a new solution is found, we'll compare every possible rotation of that
//    new solution against this one, to eliminate duplications (that are identical given rotations.)
// Note that it may seems a bit redundant to store both the id and the place sequence, because the id could
//   be calculated from the place seqence.  But it would be expensive to have to calculate the id every time
//   we examine a place sequence.
struct Solution {
    let sequenceOfPlaces:   [Place]
    let idDecimalString:    Decimal
}

// actor Solutions {
class Solutions {
    private var solutions: [Solution]
    // We generate a unique ID for ach Solution in solutions, and then
    // cache all of them here in this Set.  Why?  For easy checking to see if
    // any new Solution is a new/unique Solution.
    private var cacheOfUniqueSolutionIDs: Set<Decimal>
    // For any particular state of the game (unfinished), we generate a unique ID (Decimal)
    // such that as we recurse through all possible moves, we can quickly decide "have I been
    // here before?", and then cease searching that branch if we have already been here.
    private var cacheOfStates: Set<Decimal>

    init() {
        solutions = [Solution]()
        cacheOfUniqueSolutionIDs = Set<Decimal>()
        cacheOfStates = Set<Decimal>()
    }

    func hasSolutionId(of id: Decimal) -> Bool {
        return cacheOfUniqueSolutionIDs.contains(id)
    }

    func addSolutionId(newSolution solution: Solution) {
        if !hasSolutionId(of: solution.idDecimalString) {
            cacheOfUniqueSolutionIDs.insert(solution.idDecimalString)
            solutions.append(solution)
        }
    }
    func hasStateId(of id: Decimal) -> Bool {
        return cacheOfStates.contains(id)
    }

    func addStateId(newPlacesAddedInOrderState stateID: Decimal ) {
        cacheOfStates.insert(stateID)
    }
    
    func countSolutions() ->  Int {
        return solutions.count
    }

    func getAllSolutions() -> [Solution] {
        return solutions
    }
}

// created 23-06-24
// I had RunParallelTasks() seemingly fully functional, running syncronously in main thread.
//   But I failed to get it to run async.  Therefore I migrated that algorithm from
//   recursion to loop orientation.  This struct kinda simulates the contents of a stack
//   frame but rather....   a queue/stack (array) of these structs will be the recursive stack.
// Chose this to be a struct rather than class so that copies are made as pure copies, leaving
//   originals behind in their form.
// This struct contains the state BEFORE making the next move that was already found to be feasible,
//   so that when we return from playing out that move, we can recover state from before the move.
struct stackFrameForRunParallelTasks {

    var piece:              Piece       // current piece being played, as we iterate through all its possible places
    // No need to save place on stack, since we'll move to next place (using indexIntoPlaces) when return
    //   next to this depth
    var indexIntoPlaces:    Int         // Index of the last place considered before pushing onto stack.
    var bitString:          UInt        // Recall that this is simple sequnce of 0/1 to represent spots taken
                                        //   within the 27 possible spots of the puzzle.  This could easily be
                                        //   calc'ed from placesStack, but for speed & readability, just save it
    
    var placesStack:        [Place]     // in order, places played/added so far, up to but NOT incl current onece
    var remainingPieces:    [Piece]     // Pieces yet to be played.
    // Note that placesStack and remainingPieces are a zero sum game. Meaning that every time a new item is placed in
    //   placesStack then it corresponds to another piece being removed from remaining pieces.  So the sum or the counts
    //   for each of these two Arrays is always 7 (i.e., the seven pieces that make up thte puzzle.)
}

class UniqueIDGenerator {
    private static var staticUniqueID: Int = 0
    static var uniqueID: Int {
        staticUniqueID += 1
        return staticUniqueID
    }
}


// **********************************************************************
// Rotation and translation funcs - Bruce's hand-made code, NOT from ChatGPT or such
// **********************************************************************


// Generate and return a collection of 0/90/180/270 deg rotations on all three axies.
// Note that this function assures no duplicates.
func generateAllRotations( from matrix: [[[Int]]] ) -> [[[[Int]]]] {
    var matrixCollection = [[[[Int]]]]() // Array of 3x3x3 matricies
    // var uniqeDecimalIDs = Set<Decimal>()
    
    // load all elements with -1, in case we need to examine in debugging.
    var iNewMatrix = Array(repeating: Array(repeating: Array(repeating: -1, count: 3), count: 3), count: 3)
    var jNewMatrix = Array(repeating: Array(repeating: Array(repeating: -1, count: 3), count: 3), count: 3)
    var kNewMatrix = Array(repeating: Array(repeating: Array(repeating: -1, count: 3), count: 3), count: 3)
    
//    let id = encodeMatrixAsDecimal( from: matrix, showErr: false )
//    uniqeDecimalIDs.insert( id )
    matrixCollection.append( matrix ) // keep the original matrix as one of the possible 90 degree rotations
    
    iNewMatrix = matrix
    for _ in 0...2 {
        iNewMatrix = generate90DegRotationAroundIAxis( from: iNewMatrix )
        matrixCollection.append( iNewMatrix )
//        let id = encodeMatrixAsDecimal( from: iNewMatrix, showErr: false )
//        if !uniqeDecimalIDs.contains( id ) {
//            uniqeDecimalIDs.insert( id )
//            matrixCollection.append( iNewMatrix )
//        }
        
        jNewMatrix = iNewMatrix
        for _ in 0...2 {
            jNewMatrix = generate90DegRotationAroundJAxis( from: jNewMatrix )
            matrixCollection.append( jNewMatrix )
//            let id = encodeMatrixAsDecimal(from: jNewMatrix, showErr: false )
//            if !uniqeDecimalIDs.contains( id ) {
//                uniqeDecimalIDs.insert( id )
//                matrixCollection.append( jNewMatrix )
//            }
            
            kNewMatrix = jNewMatrix
            for _ in 0...2 {
                kNewMatrix = generate90DegRotationAroundKAxis( from: kNewMatrix )
                matrixCollection.append( kNewMatrix )
//                let id = encodeMatrixAsDecimal(from: kNewMatrix, showErr: false )
//                if !uniqeDecimalIDs.contains( id ) {
//                    uniqeDecimalIDs.insert( id )
//                    matrixCollection.append( kNewMatrix )
//                }
            }
        }
    }
    return matrixCollection
}

// rotate around ** i ** axis
func generate90DegRotationAroundIAxis( from matrix: [[[Int]]] ) -> [[[Int]]] {
    var newMatrix = Array(repeating: Array(repeating: Array(repeating: -1, count: 3), count: 3), count: 3)
    for i in 0...2 {
        for n in 0...2 {
            newMatrix[i][2-n][2] = matrix[i][  2][  n]
            newMatrix[i][  n][0] = matrix[i][  0][2-n]
        }
        newMatrix[i][2][1] = matrix[i][1][0]
        newMatrix[i][0][1] = matrix[i][1][2]
        newMatrix[i][1][1] = matrix[i][1][1] // center of the 3x3 plane, at the given value of i
    }
    return newMatrix
}

// rotate around ** j ** axis
func generate90DegRotationAroundJAxis( from matrix: [[[Int]]] ) -> [[[Int]]] {
    var newMatrix = Array(repeating: Array(repeating: Array(repeating: -1, count: 3), count: 3), count: 3)
    for j in 0...2 {
        for k in 0...2 {
            newMatrix[k][j][2] = matrix[0][j][k]
            newMatrix[k][j][0] = matrix[2][j][k]
        }
        newMatrix[0][j][1] = matrix[1][j][0]
        newMatrix[2][j][1] = matrix[1][j][2]
        newMatrix[1][j][1] = matrix[1][j][1] // center of the 3x3 plane, at the given value of j
    }
    return newMatrix
}

// rotate around ** k ** axis
func generate90DegRotationAroundKAxis( from matrix: [[[Int]]] ) -> [[[Int]]] {
    var newMatrix = Array(repeating: Array(repeating: Array(repeating: -1, count: 3), count: 3), count: 3)
    for k in 0...2 {
        for n in 0...2 {
            newMatrix[2-n][2][k] = matrix[2][  n][k]
            newMatrix[  n][0][k] = matrix[0][2-n][k]
        }
        newMatrix[2][1][k] = matrix[1][0][k]
        newMatrix[0][1][k] = matrix[1][2][k]
        newMatrix[1][1][k] = matrix[1][1][k] // center of the 3x3 plane, at the given value of k
    }
    return newMatrix
}

func translateMatrix(from matrix: [[[Int]]], deltaI di: Int,
                     deltaJ dj: Int, deltaK dk: Int) -> [[[Int]]]! {
    var m2 = zeroMatrix // array is struct, so this makes a local copy
    for i in 0..<matrix.count {
        for j in 0..<matrix[i].count {
            for k in 0..<matrix[i][j].count {
                if matrix[i][j][k] != 0 {
                    let (i2, j2, k2) = (i + di, j + dj, k + dk)
                    if i2 > 2 || i2 < 0 || j2 > 2 || j2 < 0 || k2 > 2 || k2 < 0 {
                        return nil
                    }
                    m2[i2][j2][k2] = matrix[i][j][k]
                }
            }
        }
    }
    return m2
}

// Generate and return a collection of 2*2*2=8 mirror image transforms on all three axies.
func generateAllMirrorTransforms( from matrix: [[[Int]]] ) -> [[[[Int]]]] {
    var matrixCollection = [[[[Int]]]]() // Array of 3x3x3 matricies
    var newMatrix: [[[Int]]]
    
    // Reflection orthoganal to i axis. Start this section with one, and end with two matricies
    newMatrix = matrix
    matrixCollection.append( newMatrix )
    newMatrix.reverse()   // .reverse() performs in-place reverse of array elements
    matrixCollection.append( newMatrix )
        
    // Reflection orthoganal to j axis.  Start this section with 2, and end with 4 matricies
    var tempMatrixCollection = matrixCollection
    for m in tempMatrixCollection {
        var newMatrix = m
        for i in 0...2 {
            let mi = newMatrix[i]  // m is 3x3x3. While mi is 3x3 matrix at a specific i value
            let mi_new = mi.reversed()
            newMatrix[i] = Array(mi_new)
        }
        matrixCollection.append( newMatrix )
    }

    // Reflection orthoganal to k axis.  Start this section with 4, and end with 8 matricies
    tempMatrixCollection = matrixCollection
    for m in tempMatrixCollection {
        var newMatrix = m
        for i in 0...2 {
            for j in 0...2 {
                let mij = newMatrix[i][j]  // mi is 3 element Array at a specific i, j values
                let mij_new = mij.reversed()
                newMatrix[i][j] = Array(mij_new)
            }
        }
        matrixCollection.append( newMatrix )
    }
    return matrixCollection
}
    
    
func generateAllRotationsTranslationsAndMirrorTransforms( from matrix: [[[Int]]] ) -> [[[[Int]]]] {
    let mirrorMatrices = generateAllMirrorTransforms( from: matrix )
    var matriciesFullCollection = [[[[Int]]]]()
    for mirrorMatrix in mirrorMatrices {
        let rotatedMatrices = generateAllRotations( from: mirrorMatrix )
        matriciesFullCollection += rotatedMatrices
    }
    return matriciesFullCollection
}


// **********************************************************************
// printing and debugging functions
// **********************************************************************

func getTimeAsString() -> String {
    let currentTime = Date()
    let dateFormatter = DateFormatter()
    dateFormatter.dateFormat = "yy-MM-dd HH:mm:ss"  // .timeStyle = .medium
    let formattedTime = dateFormatter.string(from: currentTime)
    return formattedTime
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

// **********************************************************************
// logging to files
// **********************************************************************

//var fileNames = [String]()
//var files = [String : File]()  //
//
//func setUpLogging( byNames names: [String] ) {
//
//}

// **********************************************************************
// Oencoding, decoding, and scoring functions
// **********************************************************************

func compressToIDBitString(from array: [[[Int]]]) -> UInt {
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
//   given a matrix fully populated with places
//   (and typically this end result will represent a winning solution)
func encodeMatrixAsDecimal(from solutionMatrix: [[[Int]]], showErr: Bool = true) -> Decimal {
    var result: Decimal = 0
    var powerOfTen = Decimal(string: "100000000000000000000000000")! // result is powerOfTen == 10^26 (NOT 27!)
    for i in 0..<solutionMatrix.count {
        for j in 0..<solutionMatrix[i].count {
            for k in 0..<solutionMatrix[i][j].count {
                let value = solutionMatrix[i][j][k]
                // debug
                if showErr {
                    if ( value < 0 ) || ( value > 7 ) {  // zero is okay, as it may be a partial solution with empty spots
                        print("Houston Problem!!! in encodePlaceSequenceAsDecimal() !!!  #49268")
                    }
                }
                result += Decimal(value) * powerOfTen
                powerOfTen /= Decimal(10)
            }
        }
    }
    return result
}

// This helper function gives us a means of creating a single, unique identifier (type Decimal) for
//   any given sequence of places that completes the puzzle.
// Example, for intuition of how to read an ecoded value:
// id: 2 000 000 222  ***** BRUCE, I think I've since reversed order of the digital signature,
//      so, todo, need to change these comments accordingly.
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

func encodePlaceSequenceAsDecimalWithNextPLace(from places: [Place], withAdditionalPlace place: Place, showErr: Bool = true) -> Decimal {
    var placesWithAdditionalPlace = places
    placesWithAdditionalPlace.append( place )
    let solutionMatrix = expandPlaceSequenceToFullArray( from: placesWithAdditionalPlace )
    let result = encodeMatrixAsDecimal( from: solutionMatrix, showErr: showErr )
    return result
}

// Low score for left/bottom level, high score for right/top level
// Since we build from bottom to top, we priortize positions with lower score.
func scoreOnJAxis(from m: [[[Int]]]) -> Double {
    var score: Double = 0.0
    for i in 0..<m.count {
        for j in 0..<m[i].count {
            for k in 0..<m[i][j].count {
                let value = m[i][j][k]
                if  value != 0 {
                    score += Double( j )
                }
            }
        }
    }
    // Gotta insure uniqueness of the score of this "place", even if various
    //   rotations/traslations of the original piece would have generated same
    //   score if we only based the score on j value, as in earlier revision.
    // SO, when we eventually sort "places" (and we sort by score, which are in the range of something
    //   like 0 - 8, we assure no duplicate scores by adding these tiny, unique fractions.
    //   Otherwise, because hash() does not assure reproducability, we will not have reproducable
    //   ordering of places upon sorting.
    var temp = Double( UniqueIDGenerator.uniqueID )
    temp = temp / 1_000_000.0
    score += temp + 1.0   // debug todo - remove that +1.0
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


// **********************************************************************
// Other utility functions
// **********************************************************************





func getPieces() -> [Piece] {    // ( [Piece], [[[[Int]]]], [UInt] ) {
    var pieces = [Piece]()
    pieces.append(Piece(name: "p1V", ordinality: 1, originalArray: p1V, originalUInt: compressToIDBitString(from: p1V)))
    pieces.append(Piece(name: "p2L", ordinality: 2, originalArray: p2L, originalUInt: compressToIDBitString(from: p2L)))
    pieces.append(Piece(name: "p3T", ordinality: 3, originalArray: p3T, originalUInt: compressToIDBitString(from: p3T)))
    pieces.append(Piece(name: "p4Z", ordinality: 4, originalArray: p4Z, originalUInt: compressToIDBitString(from: p4Z)))
    pieces.append(Piece(name: "p5A", ordinality: 5, originalArray: p5A, originalUInt: compressToIDBitString(from: p5A)))
    pieces.append(Piece(name: "p6B", ordinality: 6, originalArray: p6B, originalUInt: compressToIDBitString(from: p6B)))
    pieces.append(Piece(name: "p7P", ordinality: 7, originalArray: p7P, originalUInt: compressToIDBitString(from: p7P)))
    return pieces
}


//func recursePlaySequential( bitStringAccumulation: UInt,
//                            remainingPieces: [Piece],
//                            placesAddedInOrder: [Place],
//                            solutions: inout Solutions ) async {
//    // debug
//    var messageNew: String = ""
//    var messagePrev: String = ""
////    let depthOfRecursion = placesAddedInOrder.count
////    if depthOfRecursion == 4 {
////        print("depth of recursion: \(depthOfRecursion), at time: \(getTimeAsString())")
////    }
////    if depthOfRecursion == 1 {
////        print("depth of recursion: \(depthOfRecursion), at time: \(getTimeAsString()) ***************************************************")
////    }
////    if depthOfRecursion == 3 {
////        print("depth of recursion: \(depthOfRecursion), at time: \(getTimeAsString()) *******")
////    }
//
//    // chose one of the remaining pieces, and explore all possible positions where it can be placed
//    let upperBoundOfPieces = remainingPieces.count - 1
//    for indexIntoPieces in 0...upperBoundOfPieces {
//        var remainingPiecesNew = remainingPieces // keep a local copy on local stack, in prep for next call
//        let piece: Piece = remainingPiecesNew.remove(at: indexIntoPieces)  // remove and return the target piece
//        let places = piece.places
//        let upperBoundOfPlaces = places.count - 1
//        for indexIntoPlaces in 0...upperBoundOfPlaces {
//            let place = places[indexIntoPlaces]
//            let placeBitString = place.IDBitString
//            if placeBitString & bitStringAccumulation == 0 {
//
//                let bitStringNew = placeBitString | bitStringAccumulation  // local copy on the stack
//                var placesAddedInOrderNew = placesAddedInOrder
//                placesAddedInOrderNew.append( place )
//
//                // debug - check for duplicates, which should NEVER happen
//                if (Set(placesAddedInOrderNew)).count != placesAddedInOrderNew.count {
//                    print("Houston Problem!!  DUPLICATES!!  9348")
//                }
//
//                // debug
//                if placesAddedInOrderNew.count <= 1 {
//                    let s = placesAddedInOrderNew.map { String($0.piece.name) + " " }.joined()
//                    async let n = solutions.count()
//                    messageNew = "Status: \(s), count of solutions: \(String(describing: n ))"
//                    if messageNew != messagePrev { print( messageNew ) }
//                    messagePrev = messageNew
//                }
//
//                if placesAddedInOrderNew.count == 7 {  // success!  We found a winning solution
//                    let decimalId = encodePlaceSequenceAsDecimal( from: placesAddedInOrderNew )
//                    if await solutions.hasId( of: decimalId ) { // solutions[decimalId] != nil {
//                        return  // We've already found this soluion (without rotation, etc), so no need to continue
//                    } else {
//                        // No we'll see if we've found same solution, but in the form of a rotation
//                        let fullSolutionMatrix = expandPlaceSequenceToFullArray( from: placesAddedInOrderNew )
//                        let allPossibleRotations = generateAllRotationsTranslationsAndMirrorTransforms(from: fullSolutionMatrix )
//                        for rotatedMatrix in allPossibleRotations {
//                            let decimalId = encodeMatrixAsDecimal( from: rotatedMatrix )
//                            // Simply return from this function call if this solution (rotated) was already found
//                            if await solutions.hasId( of: decimalId ) { return }
//                        }
//                    }
//                    // So, the is a unique, new solution.  So we'll add it to our collection in "solutions"
//                    let solution = Solution( sequenceOfPlaces: placesAddedInOrderNew, idDecimalString: decimalId )
//                    await solutions.add( newSolution: solution )
//                    let count = await solutions.count()
//                    print("id: \(decimalId), # of solutions: \(count)")
//                    printColorBoardFromPlaces(places: placesAddedInOrderNew)
//                    return
//                }
//
//                await recursePlaySequential(bitStringAccumulation: bitStringNew,
//                                      remainingPieces: remainingPiecesNew,
//                                      placesAddedInOrder: placesAddedInOrderNew,
//                                      solutions: &solutions)
//            }
//        }
//    }
//    return
//}


func initializeDataStructures(_ pieces: inout [Piece] ) {
    for piece in pieces {
        // the purpose of the dict structure is to assure uniqueness of each Place (due to its unique UInt code)
        // var dictFromUIntToPlace = [ UInt : Place ]()
        var uniqueIDBitStrings = Set<UInt>()
        var places = [Place]()
        let rotatedMatrices = generateAllRotationsTranslationsAndMirrorTransforms( from: piece.originalMatrix )
        
        for m in rotatedMatrices {
            let bits: UInt = compressToIDBitString(from: m)
            if !uniqueIDBitStrings.contains( bits ) {  // We've not seen this particular place yet, so add it to collection(s)
                uniqueIDBitStrings.insert( bits )
                let place = Place( piece: piece, idBitString: bits, matrix: m )
                places.append( place )
            }
        }
        
        piece.rotCount = places.count
        for place in places {
            let array = place.matrix
            for i in -2...2 {
                for j in -2...2 {
                    for k in -2...2 {
                        if let translated = translateMatrix(from: array, deltaI: i, deltaJ: j, deltaK: k) {
                            let bits = compressToIDBitString( from: translated )
                            if !uniqueIDBitStrings.contains( bits ) {
                                uniqueIDBitStrings.insert( bits )
                                let place = Place( piece: piece, idBitString: bits, matrix: translated )
                                places.append( place )
                            }
                        }
                    }
                }
            }
        }
        
        piece.rotAndTransCount = places.count
        // NOTE:  Why are we waiting to score the places until after all places are generated?
        //   It's tricky.  In the past, we assured uniqueness by placing the places into a dict (key=UInt, value=place), and
        //   then converting that dict to array after all places generated.  BUT, because the hash() function does not generate
        //   reproducable results (across runs of the program), the ordering of that resulting array was not predictable, and thus
        //   in turn the scores were not prodictable.  Thus, the current approach.
        for place in places {
            place.score = scoreOnJAxis( from: place.matrix )
        }
        places = places.sorted( by: { $0.score < $1.score } )   // sorted() does NOT sort in-place
        piece.places = places
        
    } // pieces
}

// debug
func forDebugShowDataStructureBasics( pieces: [Piece] ) {
    // var place: Place
    let max = 30
    for piece in pieces {
        var count = 0
        let places = piece.places
        for place in places {
            var placesTemp = [Place]() // strange perhaps, as there is only one place, but it's because encodePlaceSequenceAsDecimal() needs an array
            placesTemp.append( place )
            var idx: Decimal
            idx = encodePlaceSequenceAsDecimal( from: placesTemp, showErr: false )
            print("\(String(piece.description)), index: \(count), UInt: \(String(place.IDBitString, radix: 2))")
            print("idDecimal: \(idx)")
            printColorBoardFromPlaces( places: placesTemp )
            count += 1
            if count >= max { break }
        }
    }
}

// Beginning on 23-06-24, I am migrating the following recursive function to a loop orientation instead.
// Assumptions:
//   As we enter into this func, we've been handed a game state in which the last piece was played/completed,
//     and we still need to pick the next piece (and places) to explore.
//   Likewise, we have what I'd call a "recursion in the form of a loop".  In each level of the recursion,
//      we push state onto a "stackFrame" and then again start with a new piece for which we'll
//      try all possible positions (better stated as "places").  Any viable place will cause us
//      to again push state on stack and then try a new piece.
//   This requires a bit of a "loop within a loop".
//      For each new piece we try, when we find a valid "place", then we start a new iteration
//      of all possible next pieces to follow after pushing current state onto stack
//
// The loop structure
// - while depth > 0 {
// - if piece/place (index) is viable, then
//    - check cache.  have we been here before?  if so, dont bother continuing, just pick next place to try.
//    - capture stackFrame, push it on stack, then...
//       - depth += 1
//       - set index to 0, select place[0], then "continue" the outer loop
// - increment place index
// - if index now out of range, then
//    - generate decimalString for current pieces sequence, then cache result
//       - what does caching mean here?  simply add the id to a set, to signify
//         that we've explored all outcomes from this id in the tree of all possible explorations
//    - pop stackFrame back to next level down.
//    - depth -= 1

func runParallelTasksInnerLoop(
    // info about the piece that will first be played
    // thePiece                piece:                      Piece,
    // current state of play (before "piece" is eventually played)
    bitStringUInt           bitStringOuter:             UInt,
    thePlacesAddedInOrder   outerPlacesAddedInOrder:    [Place],
    piecesYetToBePlayed     remainingPiecesOuter:       [Piece],
    theStack                stackOuter:                 [stackFrameForRunParallelTasks],
    solutionsActor          solutions:                  Solutions
)
{
    var place: Place
    var placesAddedInOrder = outerPlacesAddedInOrder // make a local copy.  ("outer" is let constant, passed into function)
    var stack = stackOuter                           // make a local copy.  (The "outer" version is a let constant as passed into function)
    var bitString = bitStringOuter                   // local copy of "let" version: bitStringOuter
    var remainingPieces = remainingPiecesOuter       // "   "
    
    // We'll enter our loop (recursion) below with this piece as first one to explore
    var piece = remainingPieces.popLast()!
    var placeIndex = 0
    
    // debug, temp, show latest state
    print("runParallelTasksInnerLoop() called")
    print(String(bitStringOuter, radix: 2))
    let id = encodePlaceSequenceAsDecimal( from: outerPlacesAddedInOrder, showErr: false )
    print("idDecimal: \(id)")
    printColorBoardFromPlaces( places: outerPlacesAddedInOrder )
    print("Next piece to be played: " + piece.description)
    
    // Current state, entering the loop "recursion":
    //   - stack has state of last successful, completed move
    //   - next piece already selected from remainingPieces
    //      -- And, placeIndex == 0, ready to iterate across places within this piece
    //   - no place selected yet, so placesAddedInOrder is awaiting next play. (So sum of counts of
    //       placesAddedInOrder + remainingPieces == 6 rather than 7)
    //   - bitString has same state as top of stack
    
    while placesAddedInOrder.count > 2 {
        // print("depth: \(placesAddedInOrder.count), next piece: \(piece.description), placeIndex: \(placeIndex)" )
        place = piece.places[placeIndex]
        
        if bitString & place.IDBitString == 0 {    // it's a viable move
            
            // Make a move (and then push state on stack) unless state is already in the cache
            
            let idDecimal = encodePlaceSequenceAsDecimalWithNextPLace(from: placesAddedInOrder, withAdditionalPlace: place)
            let hasThisSolutionBeenFound = solutions.hasSolutionId(of: idDecimal)
            
            if !solutions.hasSolutionId(of: idDecimal) {  // We've found a new, valid sequence of places
                
                // "Make the Move!" - i.e., complete this move, before pushing state on stack
                // Let's review all items in state (in order of stackFrame)....
                // piece was popped earlier
                // placeIndex is pushed as is, and will be incremented upon pop
                bitString = bitString | place.IDBitString
                placesAddedInOrder.append( place )
                // remainingPieces was popped earlier

                // BTW, we are only considering the pieces already played, but NOT the ordering
                //   in which those previous pieces were placed.  In fact, I believe we'll never have a repeat
                //   of the same ordering, but we can see something like  1,2,3,4 and then 1,4,3,2 being
                //   a repeat, and we have no need to reconsider such a repeat.
                solutions.addStateId( newPlacesAddedInOrderState: idDecimal )
                
                // Push current state onto stack, before grabbing next piece
                let stackFrame = stackFrameForRunParallelTasks(
                                                               piece: piece,
                                                               indexIntoPlaces: placeIndex,
                                                               bitString: bitString,
                                                               placesStack: placesAddedInOrder,
                                                               remainingPieces: remainingPieces
                )
                stack.append(stackFrame)
                
                // debug, track progress
                print("Stack Pushed")
                printColorBoardFromPlaces(places: placesAddedInOrder)
                
                // if remainingPieces == 0, then we've found a solution
                if remainingPieces.count == 0 {
                    
                    // debug, track progress
                    print("Solution Found!!!")
                    printColorBoardFromPlaces(places: placesAddedInOrder)
                    print()
                    
                    let decimalString = encodePlaceSequenceAsDecimal(from: placesAddedInOrder)
                    let solution = Solution(sequenceOfPlaces: placesAddedInOrder, idDecimalString: decimalString)
                    solutions.addSolutionId(newSolution: solution)
                    
                    // pop the stack, to move us back one level in recursion
                    let stackFrame = stack.removeLast()  // retrieve state from last time we were at this depth
                    piece               = stackFrame.piece
                    placeIndex          = stackFrame.indexIntoPlaces
                    bitString           = stackFrame.bitString
                    placesAddedInOrder  = stackFrame.placesStack
                    remainingPieces     = stackFrame.remainingPieces
                    
                    placeIndex += 1
                    // placeIndex += 1 // We had pushed the already-explored index onto stack, so need to increment upon return
                                       // no need to increment here, as an increment happens below
                    
                    // debug, track progress
                    print("Stack Popped")
                    printColorBoardFromPlaces(places: placesAddedInOrder)
                    print()
                }
//                else {  // since we didnt found a solution yet, we need to grab next piecs and try it out...
//                    
//                    piece = remainingPieces.popLast()!
//                    placeIndex = 0
//                    
//                }
                // We completed the previous move, so now...
                // Set up current state to examine a next piece....
                piece = remainingPieces.popLast()!
                placeIndex = 0
                // bitString lives on
                // placesAddedInOrder lives on
                // remainingPieces popped a few lines above, when setting new piece
            }
            
        }   // if bitString & place.IDBitString == 0 {    // it's a viable move
        
        placeIndex += 1
        
        // the following is a while loop vs an if stateement, because, as we pop off stack,
        //   we could overrun placeIndex limit at muptiple levels
        while placeIndex >= piece.places.count {
            // We are now done examining all possible places for this piece.
            // So, we back up to one level below on the recursion stack.
            
            if remainingPieces.count == 0 {
                // All pieces deployed/
                print("The End - of runParallelTasks()  abc1214")
                print("BRUCE - need to decide how to break out of this loop!")
            }
            
            let stackFrame = stack.removeLast()  // retrieve state from last time we were at this depth
            piece               = stackFrame.piece
            placeIndex          = stackFrame.indexIntoPlaces
            bitString           = stackFrame.bitString
            placesAddedInOrder  = stackFrame.placesStack
            remainingPieces     = stackFrame.remainingPieces
            
            placeIndex += 1 // We had pushed the already-explored index onto stack, so need to increment upon return
            
            // debug, track progress
            print("Stack Popped")
            printColorBoardFromPlaces(places: placesAddedInOrder)
            print()
        }
    }
}

//func NO_LONGER_VALID_JUST_BACKUP_runParallelTasksInnerLoop(
//                // info about the piece that will first be played
//                thePiece piece: Piece,
//                thePlace place: Place,  // Assumption: we passed in a valid place
//                // current state of play
//                bitStringUInt bitString: UInt,
//                thePlacesAddedInOrder outerPlacesAddedInOrder: [Place],
//                theStack stack:  [stackFrameForRunParallelTasks]
//                ) {
//
//    // debug, temp, show latest state
//    print("runParallelTasksInnerLoop() called")
//    print(String(bitString, radix: 2))
//    let id = encodePlaceSequenceAsDecimal( from: outerPlacesAddedInOrder, showErr: false )
//    print("\(String(piece.description)), IDBitStringUInt of place: \(place.IDBitString)")
//    print("idDecimal: \(id)")
//    printColorBoardFromPlaces( places: outerPlacesAddedInOrder )
//
//    var placesAddedInOrder = outerPlacesAddedInOrder // make a local copy.  (The "outer" version is a let constant as passed into function)
//    var stackFrame = stackFrameForRunParallelTasks (placesStack: placesAddedInOrder,
//                                                piece: piece,
//                                                indexIntoPlaces: indexIntoPlaces )
//    stack.append( stackFrame ) // think of this as "push onto stack"
//    placesAddedInOrder.append( place )
//
//    while placesAddedInOrder.count > 2 {
//        print("depth: \(placesAddedInOrder.count), piece: \(piece.description), place: \(place.IDBitString)")
//        place = piece.places[indexIntoPlaces]
//        // first, check cache, as we may be able to skip all future branches of the
//        //   tree of possible states (if we've been here before.)
//        let idDecimal = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
//        if cacheOfPaths.contains( idDecimal ) {
//            // So, we've already been to this branch of the tree of all possible paths.
//            // BTW, we are only considering the pieces already played, but NOT the ordering
//            //   in which those previous pieces were placed.  In fact, we'll never have a repeat
//            //   of the same ordering, but we can see something like  1,2,3,4 and then 1,4,3,2 being
//            //   a repeat, and we have no need to reconsider such a repeat.
//            continue
//        }
//
//        let overlappingBitString = bitString & place.IDBitString
//
//        if overlappingBitString == 0 {
//            // we've found a valid next move, as the new place has no overlap with previous places
//            stackFrame = stackFrameForRunParallelTasks(placesStack: placesAddedInOrder,
//                                                       piece: piece,
//                                                       indexIntoPlaces: indexIntoPlaces)
//            stack.append(stackFrame)
//            indexIntoPlaces = 0
//            // depth += 1
//            continue
//        }
//
//        cacheOfPaths.insert( idDecimal )
//
//        indexIntoPlaces += 1
//
//        if indexIntoPlaces >= piece.places.count {
//            // we've already considered all possible placements of this piece
//            stack.removeLast()  // pop top element from the stack
//            if let stackFrame = stack.last {  // retrieve state from last time we were at this depth
//                piece = stackFrame.piece
//                indexIntoPlaces = stackFrame.indexIntoPlaces
//                placesAddedInOrder = stackFrame.placesStack
//            } else {
//                print("The End - of runParallelTasks()  abc")
//                // return solutions
//            }
//        }  // if indexIntoPlaces
//    }
//}

// Bruce, here is longterm strategy...
// Stage 1: Temporarily, this function manually sets up one or more pieces in fixed locations
//   before iteratively trying all possible additional moves.
//   No async.
//   NOTE: during stage 1, "Solutions" will be a class (not actor).  actor funcs cannot be called from non-async funcs
// Stage 2, keep these fixed, up-front pieces in place, but do iterations async, starting a seperate
//   thread (perhaps?) with each of the obvious first moves
// Stage 3, after debugging the various options above, implement some variation that uses multithreading and
//   explores all possible moves

func runParallelTasks(
    allPieces remainingPieces: inout [Piece],
    solutionsActor solutions: inout Solutions ) {   //  }-> Solutions {   // async {
        
    // These members track state across all threads
    // var solutions = Solutions()  // thread-safe actor, to accumulate pieces sequences leading to game solutions
    // var cacheOfPaths = Set<Decimal>() // no need, this exists already wihtin Solutions
    // These members track state of a given thread
    var bitString: UInt = 0     // this is the game board(cube) in UInt format, to track occupied spots
    var place: Place
    var piece: Piece
    var id: Decimal
    var indexIntoPlaces: Int
    var placesAddedInOrder = [Place]()
    // The "stack" collection is an array, but we'll use it conceptually as a stack (pushing and popping) stackFrames
    //    as we navigate the tree of all possible game states
    var stack =  [stackFrameForRunParallelTasks]()
    var stackFrame: stackFrameForRunParallelTasks
    
    // **********************************************************************************************
    // this is here ONLY for debug. Early in process, we pre-place a few pieces, but this will
    //  not be true in final version
    
    // ONLY for debug - we'll pre-polulate the first two piece/places.
    // Once we prove that this is working (first without parallelism, then next with parallelism), then
    //  we will finally remove these first two pieces and run parallel starting with each place for the
    //  very first piece.
    // **********************************************************************************************
    
    // play the first piece, p3T🟡
    piece = remainingPieces[2] // T
    indexIntoPlaces = 0
    place = piece.places[indexIntoPlaces]
    placesAddedInOrder.append( place )
    bitString = bitString | place.IDBitString
    remainingPieces.remove(at: 2) // p3T
    
    stackFrame = stackFrameForRunParallelTasks (
        
        piece: piece,
        indexIntoPlaces: indexIntoPlaces,
        bitString: bitString,
        placesStack: placesAddedInOrder,
        remainingPieces: remainingPieces
    )
    stack.append( stackFrame ) // think of this as "push onto stack"
    
    print(String(bitString, radix: 2))
    id = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
    print("\(String(piece.description)), index: \(indexIntoPlaces), UInt: \(place.IDBitString)")
    print("idDecimal: \(id)")
    printColorBoardFromPlaces( places: placesAddedInOrder )
    
    // play the second piece, p7P♠️
    piece = remainingPieces[5] // P
    indexIntoPlaces = 2
    place = piece.places[indexIntoPlaces]
    placesAddedInOrder.append( place )
    bitString = bitString | place.IDBitString
    remainingPieces.remove(at: 5) // p7P
    
    stackFrame = stackFrameForRunParallelTasks (
        
        piece: piece,
        indexIntoPlaces: indexIntoPlaces,
        bitString: bitString,
        placesStack: placesAddedInOrder,
        remainingPieces: remainingPieces
    )
    stack.append( stackFrame ) // think of this as "push onto stack"
    
    print(String(bitString, radix: 2))
    id = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
    print("\(String(piece.description)), index: \(indexIntoPlaces), UInt: \(place.IDBitString)")
    print("idDecimal: \(id)")
    printColorBoardFromPlaces( places: placesAddedInOrder )
    
    // Now, we'll tee up the third piece, but not yet actually play it.
    // then the following "parallelizable" code will iterate across all possible places
    // for this piece.
    // play the third piece, p2L🔶,  BUT, each place for this piece will run as seperate thread
    // The "Outer" term in variable naming refers to the outer-most level of looping,
    // which eventually will be be outside all async operations while the non-outer variables
    // will live inside the async operations.  The outer loop will create approx 70 different
    // async explorations.
    // let pieceOuter = remainingPieces[1] // P
    
    // remainingPieces.remove(at: 1)
    
    // **********************************************************************************************
    // debug - this marks tne end of the debug-only setup, where two (three?) pieces are placed in advance
    // In the future, "phase 3", the following will be converted to async.  Not clear yet, but I think
    //   We'll iterate across all possible positions of one particular piece, and launch an (eventually) async
    //   Task to explore all possible outcomes for each (via runParallelTasksInnerLoop
    // **********************************************************************************************
    
    // for indexIntoPlacesOuter in 0...pieceOuter.places.count-1 {
    //        print("indexIntoPlacesOuter: \(indexIntoPlacesOuter)")
    //        let placeOuter = pieceOuter.places[indexIntoPlacesOuter]
    //        let overlappingBitString = bitString & placeOuter.IDBitString
    //        if overlappingBitString == 0 { // Found a valid move.  So let's play it out...
    //            placesAddedInOrder.append(placeOuter)
    
    // the loop that follows will focus on one piece (pieceOuter), and cycle through
    //   all possible locations (places) for that piece, and in each case we'll call runParallelTasksInnerLoop()
    //   to iterate across all possible future states from that point.
    let pieceOuter = remainingPieces.popLast()!
    for indexIntoPlacesOuter in 0...pieceOuter.places.count-1 {

        let placeOuter = pieceOuter.places[indexIntoPlacesOuter]
        let checkForOverlapsBitString = bitString & placeOuter.IDBitString
        if checkForOverlapsBitString == 0 { // No collisions. Thus, Found a valid move.  So let's play it out...
            
            placesAddedInOrder.append(placeOuter)
            let newBitString = bitString | placeOuter.IDBitString
            stackFrame = stackFrameForRunParallelTasks (
                
                piece: pieceOuter,
                indexIntoPlaces: indexIntoPlacesOuter,
                bitString: newBitString,
                placesStack: placesAddedInOrder,
                remainingPieces: remainingPieces
            )
            stack.append( stackFrame ) // think of this as "push onto stack"
            
            runParallelTasksInnerLoop(
                bitStringUInt:          newBitString,
                thePlacesAddedInOrder:  placesAddedInOrder,
                piecesYetToBePlayed:    remainingPieces, // important that this is sent as a copy
                theStack:               stack,           // important that this is sent as a copy
                solutionsActor:         solutions
            )
            
            stackFrame = stack.popLast()! // pop the stack
            // Let's review all elements of stackFrame, to assure each is in proper state...
            // pieceOuter unchanged
            // indexIntoPlacesOuter managed by the loop counter
            // bitString unchanged
            placesAddedInOrder.removeLast()
            //n remainingPieces unchanged
            
            print()
            print("🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴")
            print("The End - of runParallelTasks(), for: \(placeOuter.description)")
            print("🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴🔴")
            print()
        }
    }
}

// As of 23-06-24, I was unable to make this structure (with recursion) work as async.
//   So I'm putting this on ice, and trying to convert it (above) to a loop orientation rather than recursion.
//func runParallelTasks( allPieces pieces: inout [Piece] ) async -> Solutions {
//
//    // actor, for shared state among many tasks,
//    //   Includes an array of individual Solution objects, each of which inlcudes an array of seven "places"
//    //   where pieces each specify a place
//    var solutions = Solutions()
//
//
//    var bitString: UInt = 0     // this is the game board(cube) in UInt format, to track occupied spots
//    var placesAddedInOrder = [Place]()
//
//    // ONLY for debug - we'll pre-polulate the first two piece/places.
//    // Once we prove that this is working (first without parallelism, then next with parallelism), then
//    //  we will finally remove these first two pieces and run parallel starting with each place for the
//    //  very first piece.
//    var place: Place
//    var piece: Piece
//    var id: Decimal
//    var indexIntoPlaces: Int
//
//    // play the first piece, p3T🟡
//    piece = pieces[2] // T
//    indexIntoPlaces = 0
//    place = piece.places[indexIntoPlaces]
//    placesAddedInOrder.append( place )
//    bitString = bitString | place.IDBitString
//    print(String(bitString, radix: 2))
//    id = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
//    print("\(String(piece.description)), index: \(indexIntoPlaces), UInt: \(place.IDBitString)")
//    print("idDecimal: \(id)")
//    printColorBoardFromPlaces( places: placesAddedInOrder )
//
//    // play the second piece, p7P♠️
//    piece = pieces[6] // P
//    indexIntoPlaces = 2
//    place = piece.places[indexIntoPlaces]
//    placesAddedInOrder.append( place )
//    bitString = bitString | place.IDBitString
//    print(String(bitString, radix: 2))
//    id = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
//    print("\(String(piece.description)), index: \(indexIntoPlaces), UInt: \(place.IDBitString)")
//    print("idDecimal: \(id)")
//    printColorBoardFromPlaces( places: placesAddedInOrder )
//
//    // play the third piece, p2L🔶,  BUT, each place for this piece will run as seperate thread
//    piece = pieces[1] // P
//
//    pieces.remove(at: 2) // p3T
//    pieces.remove(at: 5) // p7P
//    pieces.remove(at: 1) // p2L
//
//        for index in 0...piece.places.count-1 {
//            place = piece.places[index]
//            var newPlacesAddedInOrder = placesAddedInOrder // copy the struct, to pass new copy to recursive function below
//            newPlacesAddedInOrder.append( place )
//            var newBitString = bitString
//
//            if newBitString & place.IDBitString == 0 {  // the new place does not overlap any previous placements
//
//
//                newBitString = newBitString | place.IDBitString
//                print("current bitstring state: " + String(bitString, radix: 2))
//                id = encodePlaceSequenceAsDecimal( from: newPlacesAddedInOrder, showErr: false )
//                print("\(String(piece.description)), index: \(index), UInt: \(place.IDBitString)")
//                print("idDecimal: \(id)")
//                printColorBoardFromPlaces( places: newPlacesAddedInOrder )
//
//                print("begin recursePlaySequential(), for index: \(index)")
//
//                taskGroup.addTask {
//
//                    await recursePlaySequential( bitStringAccumulation: newBitString,
//                                                 remainingPieces: pieces,
//                                                 placesAddedInOrder: newPlacesAddedInOrder,
//                                                 Solutions: &solutions )
//                }
//            }
//
//        } // for index...
//
//
//
//    }  // await withTaskGroup
//
//    print("The End - of runParallelTasks()")
//    return solutions
//}
// last working state of this function!!  23-06-22
//
//func runParallelTasks( allPieces pieces: inout [Piece] ) async -> Solutions {   // async {
//
//    // array of individual solutions, each of which is an array of seven "places" where pieces place
//    var solutions = Solutions()
//    var bitString: UInt = 0     // this is the game board(cube) in UInt format, to track occupied spots
//    var placesAddedInOrder = [Place]()
//
//    // ONLY for debug - we'll pre-polulate the first two piece/places.
//    // Once we prove that this is working (first without parallelism, then next with parallelism), then
//    //  we will finally remove these first two pieces and run parallel starting with each place for the
//    //  very first piece.
//    var place: Place
//    var piece: Piece
//    var id: Decimal
//    var indexIntoPlaces: Int
//
//    // play the first piece, p3T🟡
//    piece = pieces[2] // T
//    indexIntoPlaces = 0
//    place = piece.places[indexIntoPlaces]
//    placesAddedInOrder.append( place )
//    bitString = bitString & place.IDBitString
//    print(String(bitString, radix: 2))
//    id = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
//    print("\(String(piece.description)), index: \(indexIntoPlaces), UInt: \(place.IDBitString)")
//    print("idDecimal: \(id)")
//    printColorBoardFromPlaces( places: placesAddedInOrder )
//
//    // play the second piece, p7P♠️
//    piece = pieces[6] // P
//    indexIntoPlaces = 2
//    place = piece.places[indexIntoPlaces]
//    placesAddedInOrder.append( place )
//    bitString = bitString | place.IDBitString
//    print(String(bitString, radix: 2))
//    id = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
//    print("\(String(piece.description)), index: \(indexIntoPlaces), UInt: \(place.IDBitString)")
//    print("idDecimal: \(id)")
//    printColorBoardFromPlaces( places: placesAddedInOrder )
//
//    // play the third piece, p2L🔶,  BUT, each place for this piece will run as seperate thread
//    piece = pieces[1] // P
//
//    pieces.remove(at: 2) // p3T
//    pieces.remove(at: 5) // p7P
//    pieces.remove(at: 1) // p2L
//
//    for index in 0...piece.places.count-1 {
//        place = piece.places[index]
//        var newPlacesAddedInOrder = placesAddedInOrder // copy the struct, to pass new copy to recursive function below
//        newPlacesAddedInOrder.append( place )
//        var newBitString = bitString
//
//        if newBitString & place.IDBitString == 0 {  // the new place does not overlap any previous placements
//
//
//            newBitString = newBitString & place.IDBitString
//            print("current bitstring state: " + String(bitString, radix: 2))
//            id = encodePlaceSequenceAsDecimal( from: newPlacesAddedInOrder, showErr: false )
//            print("\(String(piece.description)), index: \(index), UInt: \(place.IDBitString)")
//            print("idDecimal: \(id)")
//            printColorBoardFromPlaces( places: newPlacesAddedInOrder )
//
//            print("begin recursePlaySequential(), for index: \(index)")
//
//
//            await recursePlaySequential( bitStringAccumulation: newBitString,
//                                         remainingPieces: pieces,
//                                         placesAddedInOrder: newPlacesAddedInOrder,
//                                         solutions: &solutions )
//        }
//
//    }
//
//    print("The End - of runParallelTasks()")
//    return solutions
//}

// **********************************************************************
// Real work here
// **********************************************************************

var pieces = getPieces()
initializeDataStructures( &pieces )
var solutions = Solutions()  // thread-safe actor, to accumulate pieces sequences leading to game solutions

for p in pieces {
    let name = p.name + p.emoji
    let count = p.rotAndTransCount
    print("\(name), total de-duped places: \(count)")
}

runParallelTasks( allPieces: &pieces, solutionsActor: &solutions )

print("The End")


//*****************************************************************************
// Retired code archive
//*****************************************************************************



////print()
////print("For piece #3 and all its places:")
////let piece = pieces[2]
////
////let places = piece.places
////var index: Int = 0
////for p in places {
////    let m = p.matrix
////    let s = arrayToString( from: m )
////    print("index: \(index), \n\(s)")
////    index += 1
////}
////print()
//
////print()
////let piece = pieces[6]
////let name = piece.name + piece.emoji
////let c = piece.rotAndTransCount
////print("\(name), total de-duped places: \(c)")
////let matrices = generateAllMirrorTransforms( from: piece.originalMatrix )
////for m in matrices {
////    let s = arrayToString( from: m )
////    print(s)
////}
//
////print()
////for p in pieces {
////    let name = p.name + p.emoji
////    let count = p.rotAndTransCount
////    print("************************************************")
////    print("\(name), total de-duped places: \(count)")
////    for place in p.places {
////        let s = arrayToString( from: place.matrix )
////        print(s)
////    }
////}
//
//
//// array of individual solutions, each of which is an array of seven "places" where pieces place
//var solutions = [Decimal : Solution]()
//var bitString: UInt = 0     // this is the game board(cube) in UInt format, to track occupied spots
//var placesAddedInOrder = [Place]()
//
//// debug - reorder pieces in hopes of faster finding of solutions
////var ps = [Piece]()
////ps.append( pieces[2] )
////ps.append( pieces[3] )
////ps.append( pieces[4] )
////ps.append( pieces[5] )
////ps.append( pieces[6] )
////ps.append( pieces[1] )
////ps.append( pieces[0] )
////pieces = ps
//
//
//// debug
//var place: Place
//let p1st = pieces[2] // T
//let p2nd = pieces[6] // P
//
//// debug
//// forDebugShowDataStructureBasics( pieces: [p1VPiece, p3TPiece] )
//
//// debug - we'll pre-polulate the first two pieces/places
//var idx: Decimal
//var index: Int
////****************** 1111111 ************************
//index = 0
//place = p1st.places[index]
//placesAddedInOrder.append( place )
//bitString = bitString & place.IDBitString
//print(String(bitString, radix: 2))
//
//idx = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
//print("\(String(p2nd.description)), index: \(index), UInt: \(place.IDBitString)")
//print("idDecimal: \(idx)")
//printColorBoardFromPlaces( places: placesAddedInOrder )
//
////******************* 222222 ***********************
//index = 2
//place = p2nd.places[index]
//placesAddedInOrder.append( place )
//bitString = bitString & place.IDBitString
//print(String(bitString, radix: 2))
//
//idx = encodePlaceSequenceAsDecimal( from: placesAddedInOrder, showErr: false )
//print("\(String(p2nd.description)), index: \(index), UInt: \(place.IDBitString)")
//print("idDecimal: \(idx)")
//printColorBoardFromPlaces( places: placesAddedInOrder )
//
////******************* done ***********************
//
//pieces.remove(at: 2)
//pieces.remove(at: 5)
//print("pieces remaining, before calling recursive func")
//for p in pieces { print( p.description ) }
//
//print("begin recursePlaySequential()")
//recursePlaySequential( bitStringAccumulation: bitString,
//                       remainingPieces: pieces,
//                       placesAddedInOrder: placesAddedInOrder,
//                       solutions: &solutions )
//
//var count = 1
//for (decimalId, solution) in solutions {
//    print("FOUND solution # \(count)******")
//    let placesSequence = solution.sequenceOfPlaces
//    print("id: \(decimalId)")
//    printColorBoardFromPlaces( places: placesSequence )
//}



//var tento27th = Decimal(1);  // for i in 1...27 { tento27th *= Decimal(10) }
//// debug - un-comment second section of the line above, when done
//for i in 1...27 {
//    tento27th *= Decimal(10)
//    // print(tento27th)
//}


// fileprivate func printForDebug(_ piece: Piece, _ placesAddedInOrderNew: [UInt], _ remainingPiecesLocal: [Piece], _ piecesAddedInOrderNew: [Piece]) {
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


// **********************************************************************
// Rotation and translation functions - These originated from ChatGPT 3.5
// **********************************************************************
//
// generate a collection of all possible rotation of the input matrix
// func rotateMatrix90Degrees(matrix: [[[Int]]]) -> [[[[Int]]]] {
//    var rotatedMatrices = [[[[Int]]]]() //  think of this as an array of 3x3x3 matricies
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
//                rotatedMatrices.append(rotatedMatrix)
//
//                // 23-06-13, because I know that I am missing some (?) specific rotation combinations
//                //   I'm trying this intuitive but un-proven variation.  All the following lines within this level
//                //   of indentation are added by bruce
//
//                // Apply X-axis rotation
//                for _ in 0..<yRotation {
//                    rotatedMatrix = rotateXAxis(matrix: rotatedMatrix)
//                }
//
//                // Apply Y-axis rotation
//                for _ in 0..<zRotation {
//                    rotatedMatrix = rotateYAxis(matrix: rotatedMatrix)
//                }
//
//                // Apply Z-axis rotation
//                for _ in 0..<xRotation {
//                    rotatedMatrix = rotateZAxis(matrix: rotatedMatrix)
//                }
//
//                rotatedMatrices.append(rotatedMatrix)
//
//                // Apply X-axis rotation
//                for _ in 0..<zRotation {
//                    rotatedMatrix = rotateXAxis(matrix: rotatedMatrix)
//                }
//
//                // Apply Y-axis rotation
//                for _ in 0..<xRotation {
//                    rotatedMatrix = rotateYAxis(matrix: rotatedMatrix)
//                }
//
//                // Apply Z-axis rotation
//                for _ in 0..<yRotation {
//                    rotatedMatrix = rotateZAxis(matrix: rotatedMatrix)
//                }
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
//    return rotatedLayer
//}
