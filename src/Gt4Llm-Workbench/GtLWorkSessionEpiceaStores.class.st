"
I am the Epicea work of a work session as it lies on disk: the ombu stores of its installation (pharo-local/ombu-sessions, one per VM session, kept on Refresh) and the baselines its image recorded at each start. Its work is, per store, the code changes after the baseline of that VM session (a store whose first entry continues a baseline counts whole), without the entries that replaying the recorded files logged (the ranges in the apply reports). I read files only: the own work is read on a stopped image, after a crash and across VM sessions, without the control channel.
"
Class {
	#name : 'GtLWorkSessionEpiceaStores',
	#superclass : 'Object',
	#instVars : [
		'sessionDirectory',
		'ombuDirectory'
	],
	#category : 'Gt4Llm-Workbench-OwnWork',
	#package : 'Gt4Llm-Workbench',
	#tag : 'OwnWork'
}

{ #category : 'instance creation' }
GtLWorkSessionEpiceaStores class >> of: aWorkSession [
	^ self
		sessionDirectory: aWorkSession directory
		ombuDirectory: aWorkSession installation directory / 'pharo-local' / 'ombu-sessions'
]

{ #category : 'instance creation' }
GtLWorkSessionEpiceaStores class >> sessionDirectory: aSessionDirectory ombuDirectory: anOmbuDirectory [
	^ self new
		setSessionDirectory: aSessionDirectory
		ombuDirectory: anOmbuDirectory
]

{ #category : 'private - work' }
GtLWorkSessionEpiceaStores >> baselineOf: aName startingAt: aStart among: theBaselines [
	"The baseline of this store, else the one this store continues from, or nil."

	^ theBaselines
		detect: [ :each | each reference globalName = aName ]
		ifNone: [ theBaselines detect: [ :each | each reference = aStart ] ifNone: [ nil ] ]
]

{ #category : 'accessing' }
GtLWorkSessionEpiceaStores >> baselines [
	^ GtLEpiceaBaseline allIn: sessionDirectory
]

{ #category : 'accessing' }
GtLWorkSessionEpiceaStores >> entries [
	"The session's own code changes, oldest first, across its VM sessions."

	| theBaselines theRanges theEntries |
	theBaselines := self baselines.
	theBaselines
		ifEmpty: [ ^ self
				error: 'no Epicea baseline in ' , sessionDirectory basename
						, ': its image never started with this workbench' ].
	theRanges := self loggedRanges.
	theEntries := OrderedCollection new.
	self storeFiles
		do: [ :aFile | 
			theEntries
				addAll: (self
						workIn: aFile
						after: theBaselines
						without: theRanges) ].
	^ theEntries
]

{ #category : 'accessing' }
GtLWorkSessionEpiceaStores >> entriesSinceLastStart [
	"The session's own code changes in the VM session of its latest start."

	| aBaseline theRanges |
	aBaseline := self baselines
			ifEmpty: [ ^ #() ]
			ifNotEmpty: [ :theBaselines | theBaselines detectMax: [ :each | each recordedAt ] ].
	theRanges := self loggedRanges.
	^ (self storeFiles
		select: [ :each | each basenameWithoutExtension = aBaseline reference globalName ])
		flatCollect: [ :aFile | 
			self
				workIn: aFile
				after: {aBaseline}
				without: theRanges ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionEpiceaStores >> gtBaselineProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Baseline problems';
		priority: 21;
		question: 'Which baseline files are left out, and why?';
		items: [ (GtLEpiceaBaseline problemsIn: sessionDirectory) ifEmpty: [ #('none') ] ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionEpiceaStores >> gtBaselinesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Baselines';
		priority: 20;
		question: 'After which point of each VM session does a change count as this session''s own?';
		items: [ self baselines ];
		column: 'VM session' text: [ :each | each vmSessionId ];
		column: 'After' text: [ :each | each head ];
		column: 'Recorded at' text: [ :each | each recordedAt ]
]

{ #category : 'gt-extensions' }
GtLWorkSessionEpiceaStores >> gtOwnChangesFor: aView [
	<gtView>
	| aProblem |
	aProblem := [ self entries.
		nil ] on: Error do: [ :anError | anError messageText asString ].
	aProblem
		ifNotNil: [ ^ aView textEditor
				title: 'Own changes';
				priority: 10;
				question: 'Which own changes does this session have after the baselines of its VM sessions?';
				text: [ 'The own changes cannot be read now: ' , aProblem ] ].
	^ aView columnedList
		title: 'Own changes';
		priority: 10;
		question: 'Which own changes does this session have after the baselines of its VM sessions?';
		items: [ self entries ];
		column: 'Change' text: [ :each | each content printString ]
]

{ #category : 'private - work' }
GtLWorkSessionEpiceaStores >> isLogged: anEntry in: aLog within: theStoreRanges [
	| aLocalName |
	aLocalName := (aLog referenceTo: anEntry) localName asNumber.
	^ theStoreRanges
		anySatisfy: [ :aRange | aLocalName > aRange first and: [ aLocalName <= aRange last ] ]
]

{ #category : 'private - work' }
GtLWorkSessionEpiceaStores >> isNew: anEntry in: aLog named: aName after: aBaseline [
	^ aBaseline reference globalName ~= aName
		or: [ (aLog referenceTo: anEntry) localName asNumber
				> aBaseline reference localName asNumber ]
]

{ #category : 'private - ranges' }
GtLWorkSessionEpiceaStores >> loggedRangeOf: aReport [
	| aTo aFrom |
	aTo := GtLEpiceaLogAccess referenceFromString: aReport loggedUpTo.
	aFrom := aReport loggedAfter
			ifNotNil: [ :anAfter | GtLEpiceaLogAccess referenceFromString: anAfter ].
	^ aTo globalName
		-> {(aFrom notNil and: [ aFrom globalName = aTo globalName ])
					ifTrue: [ aFrom localName asNumber ]
					ifFalse: [ 0 ].
				aTo localName asNumber}
]

{ #category : 'accessing' }
GtLWorkSessionEpiceaStores >> loggedRanges [
	"globalName -> {after. upTo} localNames of the entries that replaying the changes files of changes/sent.json logged."

	^ (self reportFiles collect: [ :each | self readReport: each ])
		select: [ :each | each notNil and: [ each loggedUpTo notNil ] ]
		thenCollect: [ :each | self loggedRangeOf: each ]
]

{ #category : 'printing' }
GtLWorkSessionEpiceaStores >> printOn: aStream [
	aStream
		nextPutAll: 'Epicea stores of ';
		nextPutAll: sessionDirectory basename
]

{ #category : 'private - ranges' }
GtLWorkSessionEpiceaStores >> readReport: aFile [
	"An unreadable report excludes no range: its changes count as the session's own work, the side that loses nothing."

	^ [ GtLChangesApplyReport fromFile: aFile ] on: Error do: [ :anError | nil ]
]

{ #category : 'private - ranges' }
GtLWorkSessionEpiceaStores >> reportFiles [
	| aDirectory |
	aDirectory := sessionDirectory / 'changes' / 'reports'.
	aDirectory exists ifFalse: [ ^ OrderedCollection new ].
	^ aDirectory directories
		inject: OrderedCollection new
		into: [ :theFiles :each | 
			theFiles
				addAll: (each filesMatching: '*.report.json');
				yourself ]
]

{ #category : 'initialization' }
GtLWorkSessionEpiceaStores >> setSessionDirectory: aSessionDirectory ombuDirectory: anOmbuDirectory [
	sessionDirectory := aSessionDirectory.
	ombuDirectory := anOmbuDirectory
]

{ #category : 'accessing' }
GtLWorkSessionEpiceaStores >> storeFiles [
	ombuDirectory exists ifFalse: [ ^ #() ].
	^ (ombuDirectory filesMatching: '*.ombu')
		sorted: [ :a :b | a modificationTime <= b modificationTime ]
]

{ #category : 'private' }
GtLWorkSessionEpiceaStores >> workIn: aFile after: theBaselines without: theRanges [
	| aLog aName theNewestFirst aBaseline theStoreRanges |
	aLog := EpLog fromFile: aFile.
	aName := aFile basenameWithoutExtension.
	theNewestFirst := aLog priorEntriesFrom: aLog headReference.
	theNewestFirst ifEmpty: [ ^ #() ].
	aBaseline := self
			baselineOf: aName
			startingAt: (theNewestFirst last tags at: #prior ifAbsent: [ nil ])
			among: theBaselines.
	aBaseline ifNil: [ ^ #() ].
	theStoreRanges := (theRanges select: [ :each | each key = aName ])
			collect: [ :each | each value ].
	^ ((theNewestFirst
		select: [ :each | 
			self
				isNew: each
				in: aLog
				named: aName
				after: aBaseline ])
		reject: [ :each | 
			each content isCodeChange not
				or: [ self
						isLogged: each
						in: aLog
						within: theStoreRanges ] ]) reversed
]
