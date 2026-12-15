"
I am one ombu file of Epicea code changes in a session folder (changes/<name>.ombu): written with OmFileStore by the side that sends them, read back with EpLog fromFile:, and applied once by the side that receives them. Applied means that my report (<name>.report.json, written by the applying image) exists.
"
Class {
	#name : 'GtLEpiceaChangesFile',
	#superclass : 'Object',
	#instVars : [
		'file'
	],
	#category : 'Gt4Llm-Workbench-Session-Transfer',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Transfer'
}

{ #category : 'accessing' }
GtLEpiceaChangesFile class >> currentVmSessionId [
	^ GtLStartupRun current
		ifNil: [ Smalltalk session id asString ]
		ifNotNil: [ :aRun | aRun vmSessionId ifNil: [ Smalltalk session id asString ] ]
]

{ #category : 'instance creation' }
GtLEpiceaChangesFile class >> on: aFileReference [
	^ self new setFile: aFileReference
]

{ #category : 'applying' }
GtLEpiceaChangesFile >> applyWith: anEpiceaLogAccess [
	^ self applyWith: anEpiceaLogAccess vmSession: self class currentVmSessionId
]

{ #category : 'actions' }
GtLEpiceaChangesFile >> applyWith: anEpiceaLogAccess vmSession: aVmSessionId [
	"Applies my entries in this VM session and writes its report. The report names the Epicea entries the apply logged, which gather leaves out."

	| aReport aBefore |
	aBefore := self headOf: anEpiceaLogAccess.
	aReport := GtLChangesApplyReport apply: self entries with: anEpiceaLogAccess.
	aReport
		fileName: file basename;
		vmSessionId: aVmSessionId;
		loggedAfter: aBefore upTo: (self headOf: anEpiceaLogAccess).
	(self reportFileIn: aVmSessionId) parent ensureCreateDirectory.
	(GtLAtomicFile on: (self reportFileIn: aVmSessionId))
		writeJson: aReport asDictionary.
	^ aReport
]

{ #category : 'accessing' }
GtLEpiceaChangesFile >> digest [
	^ (SHA256 hashMessage: file binaryContents) hex
]

{ #category : 'reading' }
GtLEpiceaChangesFile >> entries [
	"Oldest first."

	^ (EpLog fromFile: file) priorEntriesFromHead reversed
]

{ #category : 'accessing' }
GtLEpiceaChangesFile >> file [
	^ file
]

{ #category : 'private' }
GtLEpiceaChangesFile >> headOf: anEpiceaLogAccess [
	^ [ GtLEpiceaLogAccess stringFromReference: anEpiceaLogAccess headReference ]
		on: Error
		do: [ :anError | nil ]
]

{ #category : 'testing' }
GtLEpiceaChangesFile >> isApplied [
	"Applied in some VM session."

	^ self reports notEmpty
]

{ #category : 'testing' }
GtLEpiceaChangesFile >> isAppliedIn: aVmSessionId [
	^ (self reportFileIn: aVmSessionId) exists
]

{ #category : 'printing' }
GtLEpiceaChangesFile >> printOn: aStream [
	aStream
		nextPutAll: file basename;
		nextPutAll: (self isApplied ifTrue: [ ' (applied)' ] ifFalse: [ '' ])
]

{ #category : 'reading' }
GtLEpiceaChangesFile >> report [
	"The report of the latest VM session that applied me."

	^ (self reports sorted: [ :a :b | a appliedAt <= b appliedAt ])
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theReports | theReports last ]
]

{ #category : 'accessing' }
GtLEpiceaChangesFile >> reportFileIn: aVmSessionId [
	^ file parent / 'reports' / aVmSessionId
		/ (file basenameWithoutExtension , '.report.json')
]

{ #category : 'accessing' }
GtLEpiceaChangesFile >> reports [
	"One per VM session that applied me, oldest first; a report of a newer format is left out."

	| aDirectory |
	aDirectory := file parent / 'reports'.
	aDirectory exists ifFalse: [ ^ #() ].
	^ ((aDirectory directories
		collect: [ :each | each / (file basenameWithoutExtension , '.report.json') ])
		select: [ :each | each exists ])
		collect: [ :each | GtLChangesApplyReport fromFile: each ]
		thenSelect: [ :each | each notNil and: [ each appliedAt notNil ] ]
]

{ #category : 'initialization' }
GtLEpiceaChangesFile >> setFile: aFileReference [
	file := aFileReference
]

{ #category : 'writing' }
GtLEpiceaChangesFile >> write: theEntries [
	"A new store renumbers the entries and chains them (#prior), so EpLog fromFile: reads them back in order; time and author are kept. Written aside, then renamed: the file never exists half written."

	| aStore aLog aPart |
	file parent ensureCreateDirectory.
	aPart := file parent / (file basename , '.part').
	aPart ensureDelete.
	aStore := OmFileStore named: file basenameWithoutExtension inFile: aPart.
	aLog := EpLog newWithStore: aStore.
	theEntries
		do: [ :each | 
			aLog
				addEntryWith: each content
				tags: [ :theTags | 
					#(#time #author)
						do: [ :aKey | each tags at: aKey ifPresent: [ :aValue | theTags at: aKey put: aValue ] ] ] ].
	aStore flush.
	aPart exists ifFalse: [ aPart ensureCreateFile ].
	file ensureDelete.
	aPart fileSystem rename: aPart to: file.
	^ file
]
