"
I am the append-only record of what happened to one work session: journal.jsonl in its folder, one JSON line per operation start, step end and operation end, and per observation (a change of state no operation made, compared with the last journaled state), written only by the lease holder, through a GtLJsonLinesFile. Lines wait in memory until the folder exists, and I am closed when Delete moves the folder to trash, so I never create or recreate the folder. Reading me back rebuilds the operations with their steps and traces, ended or interrupted, for the views after a manager restart. I keep the problems of a read and of every failed write as GtLWorkbenchJournal does (readProblems, writeProblems, problems, the Problems view): a change to how one keeps them applies to the other.
"
Class {
	#name : 'GtLWorkSessionJournal',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'pending',
		'isClosed',
		'stateBaseline',
		'readOperations',
		'readProblems',
		'writeProblems'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'instance creation' }
GtLWorkSessionJournal class >> on: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'accessing' }
GtLWorkSessionJournal class >> sizeLimit [
	^ 1048576
]

{ #category : 'printing' }
GtLWorkSessionJournal class >> whatOf: aLine [
	| anEvent |
	anEvent := aLine at: 'event'.
	anEvent = 'stepEnded'
		ifTrue: [ ^ ((aLine at: 'step') at: 'label') , ': ' , ((aLine at: 'step') at: 'state') ].
	anEvent = 'operationStarted'
		ifTrue: [ ^ 'asked by ' , (aLine at: 'requestedBy' ifAbsent: [ '?' ]) , '; '
				, (aLine at: 'plan' ifAbsent: [ #() ]) size printString , ' steps' ].
	anEvent = 'observation'
		ifTrue: [ ^ (aLine at: 'from') , ' → ' , (aLine at: 'to') , ', no operation made it'
				, ((aLine at: 'unobservedSince' ifAbsent: [ nil ])
						ifNil: [ '' ]
						ifNotNil: [ :aTime | 
							', while no manager ran (since '
								, ((GtLTraceEntry timeFrom: aTime)
										ifNil: [ aTime ]
										ifNotNil: [ :aDateAndTime | aDateAndTime asLocal asTime print24 ])
								, ')' ]) ].
	anEvent = 'baseline'
		ifTrue: [ ^ 'observed ' , (aLine at: 'state' ifAbsent: [ '?' ])
				, ', the state the next manager compares with' ].
	^ aLine at: 'summary' ifAbsent: [ '' ]
]

{ #category : 'writing' }
GtLWorkSessionJournal >> append: aDictionary [
	"Only the lease holder writes; a line waits until the work session's folder exists."

	isClosed ifTrue: [ ^ self ].
	workSession workbench mayWrite ifFalse: [ ^ self ].
	pending add: aDictionary.
	self flush
]

{ #category : 'observations' }
GtLWorkSessionJournal >> appendBaseline: aStateKey [
	"The state an operation left, or the first one this journal saw, is persisted: a manager that starts later compares its first probe with it."

	| aLine |
	aLine := OrderedDictionary new
			at: 'event' put: 'baseline';
			at: 'operation' put: nil;
			at: 'kind' put: nil;
			at: 'workSession' put: workSession id;
			at: 'writer' put: workSession environment vmSessionId;
			at: 'time' put: workSession now printString;
			at: 'state' put: aStateKey;
			yourself.
	stateBaseline := aStateKey.
	self append: aLine.
	^ aLine
]

{ #category : 'appending' }
GtLWorkSessionJournal >> appendCrash: anImageEnd [
	"A crash or a quit by itself: anImageEnd names its event."

	| aLine |
	aLine := OrderedDictionary new
			at: 'event' put: anImageEnd journalEvent;
			at: 'operation' put: nil;
			at: 'kind' put: nil;
			at: 'workSession' put: workSession id;
			at: 'writer' put: workSession environment vmSessionId;
			at: 'time' put: workSession now printString;
			yourself.
	aLine addAll: anImageEnd asJournalDictionary.
	self append: aLine.
	^ aLine
]

{ #category : 'observations' }
GtLWorkSessionJournal >> appendObservationFrom: aFromKey to: aToKey [
	| aLine |
	aLine := OrderedDictionary new
			at: 'event' put: 'observation';
			at: 'operation' put: nil;
			at: 'kind' put: nil;
			at: 'workSession' put: workSession id;
			at: 'writer' put: workSession environment vmSessionId;
			at: 'time' put: workSession now printString;
			at: 'from' put: aFromKey;
			at: 'to' put: aToKey;
			yourself.
	stateBaseline := aToKey.
	self append: aLine.
	^ aLine
]

{ #category : 'observations' }
GtLWorkSessionJournal >> appendObservationFrom: aFromKey to: aToKey unobservedSince: aTimeString [
	"A change seen at the first probe of a manager after another manager wrote the baseline: it happened while no manager ran, after aTimeString."

	| aLine |
	aLine := OrderedDictionary new
			at: 'event' put: 'observation';
			at: 'operation' put: nil;
			at: 'kind' put: nil;
			at: 'workSession' put: workSession id;
			at: 'writer' put: workSession environment vmSessionId;
			at: 'time' put: workSession now printString;
			at: 'from' put: aFromKey;
			at: 'to' put: aToKey;
			at: 'unobservedSince' put: aTimeString;
			yourself.
	stateBaseline := aToKey.
	self append: aLine.
	^ aLine
]

{ #category : 'writing' }
GtLWorkSessionJournal >> close [
	"At Delete's commit point: the folder went to trash, nothing is written any more."

	isClosed := true.
	pending removeAll
]

{ #category : 'accessing' }
GtLWorkSessionJournal >> file [
	^ workSession directory
		ifNotNil: [ :aDirectory | aDirectory / 'journal.jsonl' ]
]

{ #category : 'reading' }
GtLWorkSessionJournal >> filesStamp [
	"The size and modification time of the rotated and the current file: what tells that the journal changed."

	^ {self rotatedFile.
		self file}
		collect: [ :aFile | 
			(aFile notNil and: [ aFile exists ])
				ifTrue: [ {aFile size.
						aFile modificationTime} ] ]
]

{ #category : 'writing' }
GtLWorkSessionJournal >> flush [
	"Through a GtLJsonLinesFile: a torn last line, left by a writer that was killed, stays a problem line of its own. Lines that cannot be written are a write problem and are dropped, as the workbench's journal drops its line, so they never hold back the lines after them."

	(self file notNil and: [ self file parent exists ]) ifFalse: [ ^ self ].
	[ self rotateIfFull.
	pending
		do: [ :each | (each at: 'workSession') ifNil: [ each at: 'workSession' put: workSession id ] ].
	(GtLJsonLinesFile on: self file) appendAll: pending ]
		on: Error
		do: [ :anError | 
			writeProblems
				add: 'journal not writable: ' , anError messageText asString , ' (lost: '
						, (', '
								join: (pending collect: [ :each | (each at: 'event' ifAbsent: [ '?' ]) asString ]))
						, ')' ].
	pending removeAll
]

{ #category : 'views' }
GtLWorkSessionJournal >> gtLinesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Journal';
		priority: 10;
		question: 'What happened to this work session, line by line: which operation started, which step ended how, who asked, and which changes no operation made?';
		items: [ self readLines ];
		column: 'Time'
			text: [ :each | 
				(GtLTraceEntry timeFrom: (each at: 'time' ifAbsent: [ nil ]))
					ifNil: [ '' ]
					ifNotNil: [ :aTime | aTime asLocal asTime print24 ] ]
			width: 70;
		column: 'Event'
			text: [ :each | each at: 'event' ]
			width: 120;
		column: 'Operation'
			text: [ :each | 
				(each at: 'operation' ifAbsent: [ nil ])
					ifNil: [ 'monitor' ]
					ifNotNil: [ :anId | (each at: 'kind') , ' ' , anId ] ]
			width: 220;
		column: 'What' text: [ :each | self class whatOf: each ]
]

{ #category : 'views' }
GtLWorkSessionJournal >> gtProblemsFor: aView [
	<gtView>
	^ aView list
		title: 'Problems';
		priority: 20;
		question: 'Which lines of the journal could not be read (a torn last line, a line of another work session), and could it not be written?';
		items: [ self readLines.
			self problems ]
]

{ #category : 'accessing' }
GtLWorkSessionJournal >> isClosed [
	^ isClosed
]

{ #category : 'observations' }
GtLWorkSessionJournal >> lastObservedLine [
	"The last line that records an observed state: an observation or a baseline. An operation that started or ended after it changed the state on purpose, so then there is none."

	self readLines
		reverseDo: [ :each | 
			| anEvent |
			anEvent := each at: 'event' ifAbsent: [ nil ].
			(#('observation' 'baseline') includes: anEvent) ifTrue: [ ^ each ].
			(#('operationStarted' 'operationEnded') includes: anEvent) ifTrue: [ ^ nil ] ].
	^ nil
]

{ #category : 'observations' }
GtLWorkSessionJournal >> lastObservedState [
	^ self lastObservedLine
		ifNotNil: [ :aLine | 
			((aLine at: 'event') = 'observation'
				ifTrue: [ aLine at: 'to' ]
				ifFalse: [ aLine at: 'state' ]) asSymbol ]
]

{ #category : 'observations' }
GtLWorkSessionJournal >> observations [
	^ self readLines select: [ :each | (each at: 'event') = 'observation' ]
]

{ #category : 'observations' }
GtLWorkSessionJournal >> observe: aStateKey [
	"Appends an observation when the probed state differs from the baseline, the last journaled state. Unknown is never a from. The first state probed after an operation ended, or with no observed state in the journal, is appended as the baseline. A baseline written by another manager makes the observation one that happened while no manager of this VM session watched."

	| aLine |
	aStateKey = #unknown ifTrue: [ ^ nil ].
	stateBaseline
		ifNil: [ aLine := self lastObservedLine.
			stateBaseline := self lastObservedState ].
	stateBaseline
		ifNil: [ self appendBaseline: aStateKey.
			^ nil ].
	stateBaseline = aStateKey ifTrue: [ ^ nil ].
	^ (aLine notNil
		and: [ (aLine at: 'writer' ifAbsent: [ nil ]) ~= workSession environment vmSessionId ])
		ifTrue: [ self
				appendObservationFrom: stateBaseline
				to: aStateKey
				unobservedSince: (aLine at: 'time' ifAbsent: [ nil ]) ]
		ifFalse: [ self appendObservationFrom: stateBaseline to: aStateKey ]
]

{ #category : 'reading' }
GtLWorkSessionJournal >> operations [
	"The journaled operations, rebuilt with their steps and traces; one that has no end line is interrupted. Observations belong to no operation. They are read again only after a file changed (filesStamp)."

	| theGroups theOperations aStamp |
	aStamp := self filesStamp.
	(readOperations notNil and: [ readOperations key = aStamp ])
		ifTrue: [ ^ readOperations value ].
	theGroups := OrderedDictionary new.
	self readLines
		do: [ :each | 
			(each at: 'operation' ifAbsent: [ nil ])
				ifNotNil: [ :anId | (theGroups at: anId ifAbsentPut: [ OrderedCollection new ]) add: each ] ].
	theOperations := theGroups values
			collect: [ :theLines | GtLWorkSessionOperation fromJournalLines: theLines workSession: workSession ].
	readOperations := aStamp -> theOperations.
	^ theOperations
]

{ #category : 'accessing' }
GtLWorkSessionJournal >> pendingLines [
	^ pending
]

{ #category : 'printing' }
GtLWorkSessionJournal >> printOn: aStream [
	aStream nextPutAll: 'Journal of '.
	workSession printOn: aStream
]

{ #category : 'accessing' }
GtLWorkSessionJournal >> problems [
	"Of the last read and of every failed write since the manager started."

	^ readProblems , writeProblems asArray
]

{ #category : 'reading' }
GtLWorkSessionJournal >> readLines [
	"The lines of the rotated and the current file. A line that does not parse (a torn last line) or that names another work session (a copied folder) is a problem of this read, not a line."

	| theLines theProblems |
	theProblems := OrderedCollection new.
	theLines := OrderedCollection new.
	{self rotatedFile.
		self file}
		do: [ :aFile | 
			aFile
				ifNotNil: [ (GtLJsonLinesFile on: aFile)
						linesDo: [ :aDictionary :aPlace | 
							(aDictionary at: 'workSession' ifAbsent: [ nil ]) = workSession id
								ifTrue: [ theLines add: aDictionary ]
								ifFalse: [ theProblems add: aPlace , ' is not a line of this work session' ] ]
						problems: theProblems ] ].
	readProblems := theProblems asArray.
	^ theLines
]

{ #category : 'observations' }
GtLWorkSessionJournal >> resetStateBaseline [
	"An operation ended: the state it left is probed next and becomes the baseline; it is not a change no operation made."

	stateBaseline := nil
]

{ #category : 'writing' }
GtLWorkSessionJournal >> rotateIfFull [
	(self file exists and: [ self file size > self class sizeLimit ])
		ifFalse: [ ^ self ].
	self rotatedFile ensureDelete.
	self file fileSystem rename: self file to: self rotatedFile
]

{ #category : 'accessing' }
GtLWorkSessionJournal >> rotatedFile [
	^ workSession directory
		ifNotNil: [ :aDirectory | aDirectory / 'journal.1.jsonl' ]
]

{ #category : 'initialization' }
GtLWorkSessionJournal >> setWorkSession: aWorkSession [
	workSession := aWorkSession.
	pending := OrderedCollection new.
	isClosed := false.
	readProblems := #().
	writeProblems := OrderedCollection new
]
