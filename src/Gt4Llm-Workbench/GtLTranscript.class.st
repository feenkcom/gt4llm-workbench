"
I am the transcript of one agent conversation: its file, the reader that reads it with all of its parse state, the GtLAgentActivity the reader fills, and the snapshot of that activity a manager persisted (session.json's activity key), which stands for the activity until I have read the file up to its end. Another file is another transcript: a conversation replaces me whole, never only my file. Only the monitor reads me (readWith:maxChunks:), under my lock, which a chat takes too (critical:); after a read that read something I announce a GtLTranscriptRead.
"
Class {
	#name : 'GtLTranscript',
	#superclass : 'Object',
	#instVars : [
		'file',
		'reader',
		'activity',
		'snapshot',
		'announcer',
		'lastReadAt',
		'access'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLTranscript class >> on: aFileOrNil [
	^ self new setFile: aFileOrNil
]

{ #category : 'accessing' }
GtLTranscript >> activity [
	^ activity
]

{ #category : 'announcing' }
GtLTranscript >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'reading' }
GtLTranscript >> critical: aBlock [
	"The monitor reads into my activity under this lock, one chunk at a time (readWith:maxChunks:); a chat that reads my turns in another process takes it too. The lock order is the work session's mutex, then this lock, never the reverse: under this lock nothing takes the work session's mutex (a chat's source answers its status, capabilities and current run without it)."

	^ access critical: aBlock
]

{ #category : 'testing' }
GtLTranscript >> exists [
	^ file notNil and: [ file exists ]
]

{ #category : 'accessing' }
GtLTranscript >> file [
	^ file
]

{ #category : 'gt-extensions' }
GtLTranscript >> gtReadingFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Reading';
		priority: 10;
		question: 'Which file is this conversation''s transcript, how much of it was read, what did the reading find, and does the activity or the persisted snapshot stand for it?';
		items: [ self readingRows ];
		column: 'Property'
			text: [ :each | each key ]
			width: 170;
		column: 'Value'
			text: [ :each | (each value ifNil: [ '' ]) gtDisplayString ifEmpty: [ '—' ] ];
		send: [ :each | each value ]
]

{ #category : 'gt-extensions' }
GtLTranscript >> gtTurnsFor: aView [
	<gtView>
	^ aView forward
		title: 'Turns';
		priority: 20;
		question: 'Which turns did the reader give, as the transcript shows them?';
		object: [ activity ];
		view: #gtTurnsFor:
]

{ #category : 'testing' }
GtLTranscript >> isCatchingUp [
	"Whether I stand for my file by the snapshot a manager persisted until I read the file up to its end, as after a restart of the manager."

	^ snapshot notNil and: [ self isCaughtUp not ]
]

{ #category : 'testing' }
GtLTranscript >> isCaughtUp [
	"Whether I have read my file up to its end; a file that is gone never catches up, so its snapshot stays."

	^ reader notNil
		and: [ file notNil and: [ file exists and: [ reader remainingBytes = 0 ] ] ]
]

{ #category : 'accessing' }
GtLTranscript >> lastReadAt [
	"When a read last read something, or nil."

	^ lastReadAt
]

{ #category : 'printing' }
GtLTranscript >> printOn: aStream [
	aStream
		nextPutAll: 'Transcript ';
		nextPutAll: (file ifNil: [ '(no file yet)' ] ifNotNil: [ :aFile | aFile basename ]);
		nextPutAll: ' · ';
		print: activity turns size;
		nextPutAll: ' turns · ';
		nextPutAll: self progressText
]

{ #category : 'accessing' }
GtLTranscript >> progressText [
	"How much of my file I have read."

	file ifNil: [ ^ 'no transcript file yet' ].
	file exists ifFalse: [ ^ 'the file does not exist (yet)' ].
	reader
		ifNil: [ ^ 'not read yet (' , file size humanReadableSISizeString , ')' ].
	self isCaughtUp
		ifTrue: [ ^ 'read up to its end (' , file size humanReadableSISizeString , ')' ].
	^ 'reading: ' , reader offset humanReadableSISizeString , ' of '
		, file size humanReadableSISizeString
]

{ #category : 'accessing' }
GtLTranscript >> readAmountText [
	"How much of my file I have read, of how much: 40 kB of 118 kB."

	^ (reader ifNil: [ 0 ] ifNotNil: [ :aReader | aReader offset ])
		humanReadableSISizeString , ' of '
		, (file
				ifNil: [ 0 ]
				ifNotNil: [ :aFile | aFile exists ifTrue: [ aFile size ] ifFalse: [ 0 ] ])
				humanReadableSISizeString
]

{ #category : 'reading' }
GtLTranscript >> readWith: anAgentKind maxChunks: aCount [
	"Called by the monitor, or by a tool that shows a transcript without a work session, which calls me itself as often as it wants to follow the file. Reads at most aCount chunks of what was appended to my file into my activity, with the reader of anAgentKind, Claude Code's without one, taking my lock for one chunk at a time, so that a chat waits for one chunk at most. Answers whether anything was read, and then announces it."

	| aChunks isRead |
	file ifNil: [ ^ false ].
	reader
		ifNil: [ reader := anAgentKind
					ifNil: [ GtLClaudeTranscriptReader on: file ]
					ifNotNil: [ anAgentKind transcriptReaderFor: self ] ].
	aChunks := 0.
	isRead := false.
	[ aChunks < aCount
		and: [ self critical: [ reader readInto: activity maxChunks: 1 ] ] ]
		whileTrue: [ isRead := true.
			aChunks := aChunks + 1 ].
	isRead ifFalse: [ ^ false ].
	lastReadAt := DateAndTime now.
	self announcer
		announce: (GtLTranscriptRead new
				transcript: self;
				yourself).
	^ true
]

{ #category : 'accessing' }
GtLTranscript >> reader [
	"Made at the first read, by the agent kind (GtLAgentKind>>#transcriptReaderFor:); nil before."

	^ reader
]

{ #category : 'accessing' }
GtLTranscript >> reader: aTranscriptReader [
	"The reader of my file, before the first read: readWith:maxChunks: makes the agent kind's; a caller may give its own, such as one with small chunks."

	reader := aTranscriptReader
]

{ #category : 'gt-extensions' }
GtLTranscript >> readingRows [
	^ {'File' -> file.
		'Exists' -> self exists.
		'Read' -> self progressText.
		'Caught up' -> self isCaughtUp.
		'Reader' -> reader.
		'Turns' -> activity turns size.
		'Records' -> activity recordCount.
		'Malformed lines' -> activity malformedLines.
		'Last read' -> lastReadAt.
		'Snapshot read back' -> snapshot.
		'Snapshot in use'
			-> ((snapshot notNil and: [ self isCaughtUp not ])
					ifTrue: [ 'the one read back, until the file is read to its end' ]
					ifFalse: [ 'the activity''s own' ]).
		'Activity' -> activity}
]

{ #category : 'initialization' }
GtLTranscript >> setFile: aFileOrNil [
	file := aFileOrNil.
	activity := GtLAgentActivity new.
	access := Mutex new
]

{ #category : 'accessing' }
GtLTranscript >> snapshot [
	"What a manager persisted of my activity (session.json's activity key), or nil."

	^ snapshot
]

{ #category : 'accessing' }
GtLTranscript >> snapshot: aDictionaryOrNil [
	snapshot := aDictionaryOrNil
]

{ #category : 'converting' }
GtLTranscript >> snapshotToWrite [
	"What session.json keeps of my activity: the snapshot read back until I read my file up to its end, then my activity's own; nil before I read anything of a file whose snapshot I do not have."

	(snapshot notNil and: [ self isCaughtUp not ]) ifTrue: [ ^ snapshot ].
	^ reader ifNotNil: [ activity snapshot ]
]

{ #category : 'accessing' }
GtLTranscript >> title [
	"The agent's title: from the snapshot of the last manager until I read my file up to its end."

	^ (snapshot notNil and: [ self isCaughtUp not ])
		ifTrue: [ snapshot at: 'title' ifAbsent: [ activity title ] ]
		ifFalse: [ activity title ]
]

{ #category : 'accessing' }
GtLTranscript >> turns [
	^ activity turns
]
