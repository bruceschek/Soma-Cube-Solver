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
    func captureThisSolution() -> Bool {
        return GameState.solutions.addSolution(placesInOrder: placesInOrder)
    }

    // for debug
    mutating func incrementCounter() { counterCacheSize += 1 }
    
    func getCountOfDecimalIDsInCache() -> Int { return GameState.solutions.getCountOfIDsInCache()  }
    
    // Generate a (hopefully) unique hash of the current board state, but specifically
    //   one that is invarient to rotation.  Thus, all boards that are rotations of one particular
    //   board will generate a unique hash.  I am confident that rotations will generate the same
    //   hash, but not certain that two different boards cannot generate the same hash.
    func getHashOfBoard() {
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
        var hash: Int = 0
        for placeIndex in 0...count-1 {
            let p0 = places[placeIndex]
            let p1 = ( placeIndex+1 == count ) ? places[0] : places[placeIndex+1]
            for blockIndex in [0, 2] {  // we'll compare poisitions of block 0 & 2 between places p) & p1.
                for axisIndex in 0...2 {   // i, j & k coordinates
                    let distance = getDistanceBetweenBlocks(firstPlace: p0, secondPlace: p1,
                                             blockInbdex: blockIndex, axisIndex: axisIndex)
                    hash = (hash << 2) & distance  // shift left by 2 bits, then add distance (consuming 2 bits)
                }
            }
        }
        
    }
    
    // ***** printing, logging, debug *************************************************
    
    // debug
    // Force a specific config of "placesInOrder" for testing
    // The input ("seq") is an Array of pairs, [pieceOrdinality, placeIndex]....
    //   Thus for each Piece we specify the specific Place where it is to be played.
//    func forDebugAssembleSpecificPlaceList( pieceAndPlaceSequence seq: [[Int]]) {
//        let pieces = getTheBasicPieces()
//        let picesRemaining = pieces  // another copy
//        var pio = [Place]()  // build a new placesInOrder
//        for element in seq {
//            let pieceOrdinality = element[0]
//            let placeIndex = element[1]
//            let piece = self.getPieceFromOrdinality(ordinality: pieceOrdinality)
//            let place = piece.places[placeIndex]
//            pio.append(place)
//        }
//        self.placesInOrder = pio
//        self.remainingPieces = piecesRemaining
//    }
    
    func getStringColorBoard() -> String {
        return getStringColorBoardFromPlaces( placesInOrder: placesInOrder )
    }
    
    func recordSolutionForDebug() {
        var s = "\n🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶🔶\n"
        s += "Found Solution, # " + String(self.countOfSolutions()) + " !!!"
        s += self.getStringColorBoard()
        print(s)
        writeLog(text: s)
    }
    
}
