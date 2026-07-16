//
//  gameState.swift
//  CubePuzzle-test
//
//  Created by Bruce Schechter on 12/28/23.
//

import Foundation

// debug, on 23-12-21, 10am, I changed from class to struct
// Why struct?  so that as we move deeper into new levels, all the state for each past level
// will be pushed onto stack and preserved for return later.
// What state?:  remainingPieces, idBitString, and so much more
struct GameState {
    static let solutions =          Solutions()
    static var basicPieces =        initializeDataStructures()
     
    private var remainingPieces:    [Piece]
    private var placesInOrder:      [Place] // Place encompasses Piece, placeIndex, bitString
    private var idBitString:        UInt
    private var level:              UInt
    
    var counterCacheSize = 0
    var counterCachHits = 0
    
    // This initializer is used only at start of the game, to set state at Level=0
    init() {
        remainingPieces = GameState.basicPieces   // makes copy since its a struct
        placesInOrder = [Place]() // record of past moves, a collection of Places (Piece, placeIndex, idBitString) )
        idBitString = 0
        level = 0
    }
    
    // This initializer is used at levels of recursion beyond Level=0
    init( prevGameState: GameState, nextPlace place: Place ) {
        let nextPiece = place.piece
        self.remainingPieces = prevGameState.remainingPieces   // cannot modify this value, until making local copy
        self.remainingPieces.removeAll { $0 == nextPiece }     //  collection of possible next pieces to play
        self.placesInOrder = prevGameState.placesInOrder       // record of past moves, a collection of Places
        self.placesInOrder.append( place )
        self.idBitString = prevGameState.idBitString + place.idBitString
        self.level = prevGameState.level + 1
    }
    
    func getLevel() -> UInt {
        if level != placesInOrder.count {
            print("ERROR in getLevel(). level:\(level), placesInOrder.count:\(placesInOrder.count)")
            print()
        }
        return level
    }
    
    func getIdBitString() -> UInt { return idBitString }
    
    func getOriginalPieces() -> [Piece] { return GameState.basicPieces }
    
    func getPieceFromEmoji( emogi s: String ) -> Piece {
        for p in GameState.basicPieces {
            if s == p.emoji {
                return p
            }
        }
        print("Big Problem in GameState.getPieceFromEmoji(), not found!!")
        return GameState.basicPieces[0] // return fake value, just to allow compile
    }
    
    func getPieceFromOrdinality( ordinality n: Int ) -> Piece {
        for p in GameState.basicPieces {
            if n == p.ordinality {
                return p
            }
        }
        print("Big Problem in GameState.getPieceFromOrdinality(), not found!!")
        return GameState.basicPieces[0] // return fake value, just to allow compile
    }
    
    func getListOfPlacesAddedInOrder() -> [Place] {
        return placesInOrder
    }
    
    // return a copy of the list of remaining pieces
    func getRemainingPieces() -> [Piece] {
        return remainingPieces
    }

    // Given the current state of gameState, asses whether a given "place"
    //   could constitute a valid next move.
    func isMoveValid( thePiece piece: Piece, thePlaceIndex placeIndex: Int ) -> Bool {
        let place = piece.places[placeIndex]
        return ( idBitString & place.idBitString ) == 0
    }
    
    func countOfSolutions() -> Int {
        return GameState.solutions.countSolutions()
    }
    
    // return true if this is first time we've found the solution,
    //   and false, if it's already captured in the solutions collection.
    func captureThisSolution( theHash hash: UInt ) -> Bool {
        // return GameState.solutions.addSolution(placesInOrder: placesInOrder)
        // let hash = getHashOfBoard()
        return GameState.solutions.addState(placesInOrder: placesInOrder, hash: hash)
    }

    // for debug
    mutating func incrementCounter() { counterCacheSize += 1 }
    
    func getCountOfHashesInCache() -> Int { return GameState.solutions.getCountOfHashesInCache()  }
    
    // Return true is the current state (GameState) has occured before
    // Return the hash of the current state
    func hasCUrrentStateOccuredBefore() -> (Bool, UInt) {
        let hash = getHashOfBoard()
        let seenBefore = GameState.solutions.isHashInTheCache(theHash: hash)
        return ( seenBefore, hash )
    }
    
    // Generate a (hopefully) unique hash of the current board state, but specifically
    //   one that is invarient to rotation.  Thus, all boards that are rotations of one particular
    //   board will generate a unique hash.  I am confident that rotations will generate the same
    //   hash, but not certain that two different boards cannot generate the same hash.
    func getHashOfBoard() -> UInt {
        // get distance between two blocks, across a given axis (i,j,k).  ranges beteen 0-2.
        @inline(__always) func getDistanceBetweenBlocks(firstPlace p0: Place, secondPlace p1: Place,
                                             blockInbdex bIndex: Int, axisIndex ai: Int) -> Int {
            let distance = p0.blockLocations[bIndex][ai] > p1.blockLocations[bIndex][ai]  ?
                p0.blockLocations[bIndex][ai] - p1.blockLocations[bIndex][ai] :
                p1.blockLocations[bIndex][ai] - p0.blockLocations[bIndex][ai]
            return distance
        }
        
        let places = self.placesInOrder.sorted { $0.piece.ordinality < $1.piece.ordinality }
        let count = places.count
        
        // special case of start of game, when board is clear
        if count <= 0 {
            return 0
        }
        
        // debug
        var s = "==================================================================\n"
        print(s)
        writeLog(text: s)
        
        var hash: UInt = 0
        for placeIndex in 0...count-1 {
            let p0 = places[placeIndex]
            let p1 = ( placeIndex+1 == count ) ? places[0] : places[placeIndex+1]
            for blockIndex in [0, 2] {  // we'll compare poisitions of block 0 & 2 between places p) & p1.
                
                // debug
                let coordinates0 = p0.blockLocations[blockIndex]
                let coordinates1 = p1.blockLocations[blockIndex]
                s = "\(p0.piece.name)\(p0.piece.emoji), blockLocation: \(coordinates0.description),  "
                s += "\(p1.piece.name)\(p1.piece.emoji), blockLocation: \(coordinates1.description)\n"
                print(s)
                writeLog(text: s)
                
                for axisIndex in 0...2 {   // i, j & k coordinates
                    let distance = getDistanceBetweenBlocks(firstPlace: p0, secondPlace: p1,
                                             blockInbdex: blockIndex, axisIndex: axisIndex)
                    // shift left by 2 bits, then add distance (which consumes only 2 bits)
                    hash = (hash << 2) | UInt(distance)
                    
                    //debug
                    s = ""
                    let ijk = "ijk"
                    let index = ijk.index(ijk.startIndex, offsetBy: axisIndex)
                    let axis = ijk[index]
                    
                    s += "piece0: \(p0.piece.name)\(p0.piece.emoji), " +
                         "piece1: \(p1.piece.name)\(p1.piece.emoji), " +
                         "piece# :\(placeIndex), blockI:\(blockIndex), " +
                         "axis: \(axis), d: \(distance)"
                    
                    print(s)
                    writeLog(text: s + "\n")
                }
            }
        }
        
        // debug
        print("==================================================================")
        writeLog(text: "==================================================================")
        
        return hash
    }
    
    // ***** printing, logging, debug *************************************************
    
    func getStringColorBoard() -> String {
        return getStringColorBoardFromPlaces( placesInOrder: placesInOrder )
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
    // let idDecimalString:    Decimal
    let hash:               UInt
}

// actor Solutions {
// This class(actor) collects all known solutions and also caches intermediate
//   states to reduce redundency of exploring states already seen
class Solutions {
    private var solutions: [Solution]
    
    // We generate a unique ID for ach Solution in solutions, and then
    // cache all of them here in this Set.  Why?  For easy checking to see if
    // any new Solution is a new/unique Solution.
    // private var cacheOfUniqueSolutionIDs: Set<Decimal>
    
    // For any particular state of the game (unfinished!!), we generate a unique ID (Decimal)
    // such that as we recurse through all possible moves, we can quickly decide "have I been
    // here before?", and then cease searching that branch if we have already been here.
    // The cacheOfUniqueSolutionIDs and cacheOfStates sets should be mutually exclusive, since
    // the former are successful solutions and the later are unfinished/partial states (that may
    // or may not lead to a solution.)
    // private var cacheOfStates: Set<Decimal>
    
    // cacheOfStates captures not only intermediate states but also final solution states.
    //   In turn, the solutions are ALSO captured in "solutions" above.
    private var cacheOfHashes: Set<UInt>

    init() {
        solutions = [Solution]()
        // cacheOfUniqueSolutionIDs = Set<Decimal>()
        // cacheOfStates = Set<Decimal>()
        cacheOfHashes = Set<UInt>()
    }

//    func hasSolutionId(of id: Decimal) -> Bool {
//        return cacheOfUniqueSolutionIDs.contains(id)
//    }
//    
    // Check to see if current state is in cache.  If so, no need to process this branch of tree again.
    //   Also, load the current state into cache if not already there.
//    func isPlacesSequenceInStateCache( thePlacesInOrder placesInOrder: [Place] ) -> Bool {
//        let decimalID = encodePlaceSequenceAsDecimal(from: placesInOrder)
//        if cacheOfStates.contains( decimalID ) {
//            
//            // debug
//            // let s = String(decimalID) // String() is not able to take Decimal type as parameter.
////            let s = NSDecimalNumber(decimal: decimalID).description
////            print("Found In Cache, id = " + s)
//        
//            return true
//        }
//        // cacheOfStates.insert( decimalID )
//        let decimalIDsForAllRotations = generateAllRotationsAsDecimalIDs( placesInOrder: placesInOrder )
//        for id in decimalIDsForAllRotations { cacheOfStates.insert( id ) }
//        return false
//    }
    
//    func addPlacesSequenceToStateCache( placesInOrder places: [Place] ) {
//        let decimalID = encodePlaceSequenceAsDecimal(from: places)
//        cacheOfStates.insert( decimalID )
//    }
    
    // return true if this is first time we've found the solution,
    //   and false, if it's already captured in the solutions collection.
//    func addSolution( placesInOrder: [Place] ) -> Bool {
//        if placesInOrder.count < 7 { print("ERROR, in Solutions.addSolution(), not enough moves!!!! 205103") }
//        let decimalID = encodePlaceSequenceAsDecimal( from: placesInOrder )
//        if !cacheOfStates.contains(decimalID) {
//            cacheOfStates.insert(decimalID)
//            let solution = Solution( placesInOrder: placesInOrder, idDecimalString: decimalID)
//            solutions.append(solution)
//            return true
//        } else {
//            return false
//        }
//    }
    
    // return true if this is first time we've found the solution,
    //   and false, if it's already captured in the solutions collection.
    func addState( placesInOrder: [Place], hash: UInt ) -> Bool {

        if !cacheOfHashes.contains(hash) {
            if placesInOrder.count == 7 {
                let solution = Solution(placesInOrder: placesInOrder, hash: hash)
                solutions.append(solution)
            }
            cacheOfHashes.insert(hash)
            return true
        } else {
            return false
        }
    }
    
    func isHashInTheCache(theHash hash: UInt) -> Bool {
        return cacheOfHashes.contains(hash)
    }
    
    func countSolutions() ->  Int {
        return solutions.count
    }

    func getAllSolutions() -> [Solution] {
        return solutions
    }
    
    // for debug only
    func getCountOfHashesInCache() -> Int {
        return cacheOfHashes.count
    }
}
