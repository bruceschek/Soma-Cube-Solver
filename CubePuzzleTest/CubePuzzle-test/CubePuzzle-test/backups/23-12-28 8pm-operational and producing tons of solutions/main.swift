// TODO, the big items!
// - problem!, always returns the same piece: func identifyNextPieceToBePlayed() -> Piece { return remainingPieces.last! }
// - ideally, let's refine until we count the known count of solutions that is identified in wikipedia
// - is caching of previous gamestates working?  Maybe gather some stats.
// - clear out all "todo" and "debug"
//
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
//     while a piece can exist within a large number (40-100-ish?) possible places.
//     A place corresponds to only to one and only one piece.  The location specified in two ways:
//     (1) idBitString and (2) matrix fields.  These are repetitive of the same underlying info, but we
//     store both here to save computation time by not having to convert back and forth over time.
// "GameState" - an all-encompassing view of the current state of the game, including all the moves
//     taken in the past that brought us to the current state.
// "solution" - A "solution" is simply a solution to the puzzle.
//     It contains (1) an array of Places, in order of placement. (In the end, order of placement
//     need not matter.  But some orchestrations may optimmize to build from
//     bottom to top (as humans would do with physical blocks) in which case order matters.
//     It also contains (2) an "idDecimalString", defined below
// "idDecimalString" - A Decimal integer, 27 (=3*3*3) digits in length,
//     as a unique identifier of each
//     of all possible solutions (but independent of ordering of placement of pieces).
// "idBitString" - a bitstring representing the game board and simply specifying which of
//     the spots are empty (0) or occupied (1).
// "matrix" - represents the 3D view of the game board, and within each cell is either
//     no piece (0) or a numerical representation of one element of a piece.  The number (1-7)
//     corresponds to p1V, p2L, etc. defined below, as well as to the "basicPieces" member
//     within GameState
//
//      Interpretation (visually) of i, j, k (i.e., x, y, z axes)...
//      j - up/down vertically, think z axis
//      k - identifies vertical plane, think x axis
//      i - index of horizontal plane, think y axis
//      I think of the left block as bottom and right block as top
//      So, when scoring an element, give 2 pts for left block (j==0) and 0 pts for right block (j==2) -
//      Not sure if this sentance is accurate as of 23-07-29
//          -----------------------------
//          | 0 0 0 | | 0 0 0 | | 0 0 0 | i == 0
//          | 0 0 0 | | 0 0 0 | | 0 1 0 | i == 1
//          | 0 0 0 | | 0 0 0 | | 1 1 1 | i == 2
//          -----------------------------
//            j == 0    j == 1    j == 2
//            k=0 1 2   k=0 1 2   k=0 1 2


import Foundation

// debug
var countRecursion = 0

// **********************************************************************
// Log File Management
// **********************************************************************


func prepLogFileForWriting(to fileName: String) -> Foundation.URL? {
    
    var fileURL: Foundation.URL? = nil
    // Get the Documents directory
    if let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
        // Define the subdirectory name
        let subdirectoryName = "/main/dev/swift/cubePuzzle/CubePuzzleTest/CubePuzzle-test/CubePuzzle-test/results"
        
        // Create a URL for the subdirectory
        let tempDirectory = documentsDirectory.appendingPathComponent(subdirectoryName, isDirectory: true)
        
        // Define the file name within the subdirectory
        // fileName = "output.txt"
        fileURL = tempDirectory.appendingPathComponent(fileName)
    } else {
        print("Failed to set up file for writing")
    }
    
    // Write to the file, to establish it, ahead of later additions
    let content = " "
    do {
        try content.write(to: fileURL!, atomically: false, encoding: .utf8)
    } catch {
        print("Error creating file. 7502138, error: \(error)")
    }
    
    return fileURL
}

//func writeToLogWithFileDetail(to fileName: String, at url: Foundation.URL, text content: String ) {
//    // Write to the file
//    do {
//        try content.write(to: url, atomically: false, encoding: .utf8)
//        // print("File successfully written at: \(url.path)")
//    } catch {
//        print("Error creating file. \(error)")
//    }
//}

func writeToLogWithFileDetail(to fileName: String, at url: Foundation.URL, text content: String) {
    // Open the file for appending
    do {
        let fileHandle = try FileHandle(forWritingTo: url)

        // Move the file pointer to the end of the file
        fileHandle.seekToEndOfFile()

        // Append the new content
        fileHandle.write(content.data(using: .utf8)!)

        fileHandle.closeFile()

        // print("File content appended successfully.") // Uncomment if you want to print a success message
    } catch {
        print("Error appending to file. \(error)")
    }
}

func writeLog(text content: String) {
    writeToLogWithFileDetail(to: logFileName, at: url, text: content)
}

let logFileName = "results-" + getCurrentDateTime() + ".txt"
let url = prepLogFileForWriting(to: logFileName)!

// **********************************************************************
// Set up the basic data structures for gane board, pieces, etc
// **********************************************************************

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

// For some specific Piece, this Place describes a specific location
// Note that the idBitString and the matrix fields are equivalent, but we store both to save
//   (potential?) time converting back and forth in various contexts.
class Place: CustomStringConvertible, Equatable, Hashable {
    var piece:          Piece
    var idBitString:    UInt
    var matrix:         [[[Int]]]

    // Inner indecies sequence through the three axies (i,j,k) as location of specific block,
    //   while the outer dequences through the four (or three) block locations that make up a specific Place
    var blockLocations: [[Int]]
    var hash:           UInt 
    var score:          Double    // = Double( -1 )
    
    init( piece:            Piece,
          idBitString:      UInt,
          matrix:           [[[Int]]]
        )
    {
        self.piece =        piece
        self.idBitString =  idBitString
        self.matrix =       matrix
        self.blockLocations = [[Int]]()
        self.hash =         0
        self.score =        -1.00
    }
    
    static func == (lhs: Place, rhs: Place) -> Bool {
        return ( lhs.piece == rhs.piece ) && ( lhs.idBitString == rhs.idBitString )
    }
  
    func hash(into hasher: inout Hasher) { // use the synthesized implementation of hash(into:)
        hasher.combine(piece)
        hasher.combine(idBitString)
    }
    
    var description: String {
        return "Piece(\(piece.emoji)), Place ID: \(String(idBitString, radix: 2))"
    }
}

// A solution is a sequence of moves (each is Tuple (Piece, placeIndex, idBitString) ) leading to a completed puzzle.
// Each has a unique id.  Each time a new solution is found, we'll compare every possible rotation of that
//    new solution against this one, to eliminate duplications (that are identical given rotations.)
// Note that it may seems a bit redundant to store both the id and the place sequence, because the id could
//   be calculated from the place seqence.  But it would be expensive to have to calculate the id every time
//   we examine a place sequence.
struct Solution {
    let placesInOrder:      [Place]
    let idDecimalString:    Decimal
}

// actor Solutions {
class Solutions {
    private var solutions: [Solution]
    
    // We generate a unique ID for ach Solution in solutions, and then
    // cache all of them here in this Set.  Why?  For easy checking to see if
    // any new Solution is a new/unique Solution.
    private var cacheOfUniqueSolutionIDs: Set<Decimal>
    
    // For any particular state of the game (unfinished!!), we generate a unique ID (Decimal)
    // such that as we recurse through all possible moves, we can quickly decide "have I been
    // here before?", and then cease searching that branch if we have already been here.
    // The cacheOfUniqueSolutionIDs and cacheOfStates sets should be mutually exclusive, since
    // the former are successful solutions and the later are unfinished/partial states (that may
    // or may not lead to a solution.)
    private var cacheOfStates: Set<Decimal>

    init() {
        solutions = [Solution]()
        cacheOfUniqueSolutionIDs = Set<Decimal>()
        cacheOfStates = Set<Decimal>()
    }

    func hasSolutionId(of id: Decimal) -> Bool {
        return cacheOfUniqueSolutionIDs.contains(id)
    }
    
    // Check to see if current state is in cache.  If so, no need to process this branch of tree again.
    //   Also, load the current state into cache if not already there.
    func isPlacesSequenceInStateCache( thePlacesInOrder placesInOrder: [Place] ) -> Bool {
        let decimalID = encodePlaceSequenceAsDecimal(from: placesInOrder)
        if cacheOfStates.contains( decimalID ) {
            
            // debug
            // let s = String(decimalID) // String() is not able to take Decimal type as parameter.
//            let s = NSDecimalNumber(decimal: decimalID).description
//            print("Found In Cache, id = " + s)
        
            return true
        }
        // cacheOfStates.insert( decimalID )
        let decimalIDsForAllRotations = generateAllRotationsAsDecimalIDs( placesInOrder: placesInOrder )
        for id in decimalIDsForAllRotations { cacheOfStates.insert( id ) }
        return false
    }
    
    func addPlacesSequenceToStateCache( placesInOrder places: [Place] ) {
        let decimalID = encodePlaceSequenceAsDecimal(from: places)
        cacheOfStates.insert( decimalID )
    }
    
    // return true if this is first time we've found the solution,
    //   and false, if it's already captured in the solutions collection.
    func addSolution( placesInOrder: [Place] ) -> Bool {
        if placesInOrder.count < 7 { print("ERROR, in Solutions.addSolution(), not enough moves!!!! 205103") }
        let decimalID = encodePlaceSequenceAsDecimal( from: placesInOrder )
        if !cacheOfStates.contains(decimalID) {
            cacheOfStates.insert(decimalID)
            let solution = Solution( placesInOrder: placesInOrder, idDecimalString: decimalID)
            solutions.append(solution)
            return true
        } else {
            return false
        }
    }
    
    func countSolutions() ->  Int {
        return solutions.count
    }

    func getAllSolutions() -> [Solution] {
        return solutions
    }
    
    // for debug only
    func getCountOfIDsInCache() -> Int {
        return cacheOfStates.count
    }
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

// wrapper for GenerateAllRotations, to allow input of placesAddedInOrder instead of
//   matrix representaton.  This works for both intermediate states of game play
//   and also for full/final solutions
func generateAllRotationsAsDecimalIDs( placesInOrder: [Place] ) -> [Decimal] {
    // let placesInOrder = extractPlacesFromMoves( moves: moves )
    let matrixRepresentation = expandPlaceSequenceToFullArray( from: placesInOrder )
    let allRotatedMatricies = generateAllRotations(from: matrixRepresentation )
    var decimalIDs = [Decimal]()
    for m in allRotatedMatricies { decimalIDs.append( encodeMatrixAsDecimal(from: m)) }
    return decimalIDs
}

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

func getStringColorBoardFromPlaces(placesInOrder: [Place]) -> String {
    
    var m = Array(repeating: Array(repeating: Array(repeating: "⚪️", count: 3), count: 3), count: 3)
    var s = "\n------------------------------------\n"
    
    for place in placesInOrder {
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
    return s
}

func getStringColorBoardFromMatrix( matrix: [[[Int]]] ) -> String {
    var m = Array(repeating: Array(repeating: Array(repeating: "⚪️", count: 3), count: 3), count: 3)
    var s = "\n"
    for i in 0..<m.count {
        for j in 0..<m[i].count {
            for k in 0..<m[i][j].count {
                let value = matrix[i][j][k]
                if value > 0 {
                    m[i][j][k] = String(emojiChars[value])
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
    return s
}

func getStringListOfAllPossiblePlaces(_ gameState: GameState) -> String {
    var s = ""
    for piece in gameState.getOriginalPieces() {
        s += "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~\n"
        s += "piece: \(piece.name)\(piece.emoji)\n"
        s += "~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~\n"
        for (index, place) in piece.places.enumerated() {
            s += String(index) + "\n"
            s += getStringColorBoardFromMatrix(matrix: place.matrix) + "\n"
        }
    }
    return s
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
// Oencoding, decoding, and scoring functions
// **********************************************************************

func extractPlacesFromMoves( moves: [(Piece,Int,UInt)] ) -> [Place] {
    var places = [Place]()
    for move in moves {
        let ( piece, placeIndex, _ ) = move
        places.append( piece.places[placeIndex] )
    }
    return places
}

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

// Take a sequences of places (presumably leading to a successful solution to the game)
// and use that info to populate an array (made up of Ints 1-7) representing
// that full solution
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
    
    // debug
    // printColorBoardFromMatrix( matrix: solutionMatrix )
    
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

//func getCurrentDateTime() -> String {
//    let dateFormatter = DateFormatter()
//    dateFormatter.dateFormat = "yy-MM-dd hh:mm:ss a"
//
//    // Set the locale to ensure a consistent time separator
//    dateFormatter.locale = Locale(identifier: "en_US_POSIX")
//
//    let currentDateTime = Date()
//    let formattedDateTime = dateFormatter.string(from: currentDateTime)
//
//    return formattedDateTime
//}

func getCurrentDateTime() -> String {
    let dateFormatter = DateFormatter()
    dateFormatter.dateFormat = "yy-MM-dd hh-mm-ss a" // ":" not allowed in file names.

    let currentDateTime = Date()
    let formattedDateTime = dateFormatter.string(from: currentDateTime)

    return formattedDateTime
}

func getTheBasicPieces() -> [Piece] {    // ( [Piece], [[[[Int]]]], [UInt] ) {
    var pieces = [Piece]()
    // I believe this is good starting point, as all solutions require p#t to lay flush with an outer surface
    // with its 3-in-a-row nodes along an edge of the cube
    pieces.append(Piece(name: "p3T", ordinality: 3, originalArray: p3T, originalUInt: compressToIDBitString(from: p3T)))
    pieces.append(Piece(name: "p1V", ordinality: 1, originalArray: p1V, originalUInt: compressToIDBitString(from: p1V)))
    pieces.append(Piece(name: "p2L", ordinality: 2, originalArray: p2L, originalUInt: compressToIDBitString(from: p2L)))
    pieces.append(Piece(name: "p4Z", ordinality: 4, originalArray: p4Z, originalUInt: compressToIDBitString(from: p4Z)))
    pieces.append(Piece(name: "p5A", ordinality: 5, originalArray: p5A, originalUInt: compressToIDBitString(from: p5A)))
    pieces.append(Piece(name: "p6B", ordinality: 6, originalArray: p6B, originalUInt: compressToIDBitString(from: p6B)))
    pieces.append(Piece(name: "p7P", ordinality: 7, originalArray: p7P, originalUInt: compressToIDBitString(from: p7P)))
    return pieces
}

func initializeDataStructures() -> [Piece] {
    let pieces = getTheBasicPieces()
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
        var placesTemp = [Place]()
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
                                placesTemp.append( place )  // Cannot modify places while iterating through places
                            }
                        }
                    }
                }
            }
        }
        places.append(contentsOf: placesTemp)
        
        for place in places {
            let array = place.matrix
            for i in 0...2 {
                for j in 0...2 {
                    for k in 0...2 {
                        if array[i][j][k] != 0  {
                            place.blockLocations.append( [ i, j, k] )
                        }
                    }
                }
            }
        }
        
        piece.rotAndTransCount = places.count
        // NOTE:  Why are we waiting to score the places until after all places are generated?
        //   It's tricky.  In the past, we assured uniqueness by placing the places into 
        //   a dict (key=UInt, value=place), and then converting that dict to array
        //   after all places generated.  BUT, because the hash() function does not
        //   generate reproducable results (across runs of the program), the ordering
        //   of that resulting array was not predictable, and thus
        //   in turn the scores were not prodictable.  Thus, the current approach.
        for place in places {
            place.score = scoreOnJAxis( from: place.matrix )
        }
        places = places.sorted( by: { $0.score < $1.score } )   // sorted() does NOT sort in-place
        piece.places = places
        
    } // pieces
    
    // for debug and testing
    // For testing, we'd like to constrain the places within each piece so that execution
    //   will be spead up by vast orders of magnitude.
    
    
    func getPieceFromOrdinality( ordinality n: Int ) -> Piece {
        for p in pieces {
            if n == p.ordinality {
                return p
            }
        }
        print("HUGE problem in getPieceFromOrdinality()")
        return pieces[10]  // error condition
    }
        
    // debug
    // for testing, force a specific, constrained set of places for all pieces.
    //
    //    let constrainedPlaces: [Int : [Int] ] = [
    //        1: [112],
    //        2: [119],
    //        3: [0],
    //        4: [8],
    //        5: [96],
    //        6: [4],
    //        7: [51]
    //        ]
    //
    //    // var modifiedPieces: [Piece] = [Piece]()
    //
    //    for (ord, placeIndecies) in constrainedPlaces {
    //        let p = getPieceFromOrdinality(ordinality: ord)
    //        let fullListOfPlaces = p.places // copy of list of all places fpr this piece, p
    //        var newListOfPlaces: [Place] = [Place]()
    //        for placeIndex in placeIndecies {
    //            newListOfPlaces.append( fullListOfPlaces[placeIndex] )
    //        }
    //        p.places = newListOfPlaces
    //        // modifiedPieces.append(p)
    //    }
    
    return pieces
}

// todo, need to implement state caching to prevent repeated examination of multiple equivalent game states.
func runRecursivePlay( gameState: GameState ) {
    // debug
    countRecursion += 1
    if countRecursion % 1_000_000 == 0 {
        let formattedString = countRecursion.formatted(.number)
        print("recursion level: \(formattedString)")
    }
    
// debug
//    if gameState.getLevel() <= 7 {
//        var s = "--------------------------------------------------------------\n"
//        s += "Level<\(gameState.getLevel())>"
//        s += gameState.getStringColorBoard()
//        print(s)
//        writeLog(text: s)
//    }
    
    if gameState.getLevel() == 7 {
        if gameState.captureThisSolution() {
            var s = "\n🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶\n"
            s += "Found Solution, # " + String(gameState.countOfSolutions()) + " !!!"
            s += gameState.getStringColorBoard()
            print(s)
            writeLog(text: s)
        }
    }
    
    // for piece in gameState.getRemainingPieces() {
    let pieces = gameState.getRemainingPieces()
    if pieces.count > 0 {
        let piece = pieces.first!
        let placeCount = piece.places.count
        for placeIndex in 0 ... placeCount-1 {
            if gameState.isMoveValid( thePiece: piece, thePlaceIndex: placeIndex ) {
                let nextPlace = piece.places[ placeIndex ]
                runRecursivePlay( gameState: GameState(prevGameState: gameState, nextPlace: nextPlace) )
            }
        } // for placeIndex...
    }
    // }   // for piece in remainingPiecesLocalCopy
    // if we reach this point, then we've exhaused all pieces/plays at the current level
}

// **********************************************************************
// Real work here
// **********************************************************************

writeLog(text: "Let's Get Started !!")

let gameState = GameState()

var pieces = gameState.getOriginalPieces()
for p in pieces {
    let name = p.name + p.emoji
    let count = p.rotAndTransCount
    var s = "\n"
    s += "\(name), total de-duped places: \(count)\n"
    let id = encodeMatrixAsDecimal(from: p.originalMatrix)
    s += "DecimalID: " + NSDecimalNumber(decimal: id).description
    s += getStringColorBoardFromMatrix(matrix: p.originalMatrix)
    print(s)
    writeLog(text: s)
}

let allPlacesString = getStringListOfAllPossiblePlaces(gameState)
writeLog(text: allPlacesString)

// runParallelTasks( allPieces: &pieces, solutionsActor: &solutions )

runRecursivePlay(gameState: gameState )

print("The End")



//*****************************************************************************
// Retired code archive
//*****************************************************************************



