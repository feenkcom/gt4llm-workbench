"
I am the transcript of one agent conversation: its JSONL file, how much of the file was read, and the activity built from it.

The monitor reads me as the file grows ({{gtMethod:GtLTranscript>>#readWith:maxChunks:}}). The agent kind makes gt4llm's entry reader for the agent's format ({{gtClass:GtLSessionEntryReader}}, {{gtMethod:GtLAgentKind>>#entryReaderFor:}}). The reader reads the appended chunks into entries, and a {{gtClass:GtLAgentActivityBuilder}} applies them to my {{gtClass:GtLAgentActivity}}. A file that was replaced or got shorter is read again from its start. After each read that found something I announce a {{gtClass:GtLTranscriptRead}}.

Rules:
- A Chat reads my turns in another process, under my lock ({{gtMethod:GtLTranscript>>#critical:}}). Each chunk is read and decoded outside the lock and only applied under it, so a Chat waits for one apply at most. Reads run one at a time, and I refuse a read from a process that holds my lock.
- After the workbench image restarts, the snapshot it persisted (the activity key of session.json) stands for my activity until I have read the file to its end ({{gtMethod:GtLTranscript>>#isCatchingUp}}). A file that is gone never catches up, so its snapshot stays.
- Another file is another transcript: a conversation replaces me whole, never only my file.
- Some facts need the whole file and the subagents' files (the turns a rewind or a retry left off the latest branch, a subagent's content, the tokens with subagents): I read them through gt4llm's stored session of my file ({{gtMethod:GtLTranscript>>#storedSession}}, {{gtMethod:GtLAgentKind>>#storedSessionOn:}}), only when a view asks, never on a monitor tick. Only Claude Code has one; for another format these facts come from its entries alone.
"
Class {
	#name : 'GtLTranscript',
	#superclass : 'Object',
	#instVars : [
		'file',
		'reader',
		'builder',
		'snapshot',
		'access',
		'announcer',
		'lastReadAt',
		'longestApplyMs',
		'reading',
		'appliedOffset',
		'holder',
		'storedSession',
		'branchMarks',
		'agentKind'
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
	^ builder activity
]

{ #category : 'announcing' }
GtLTranscript >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'private' }
GtLTranscript >> branchesUpTo: anOffset [
	"The branches of my file (gt4llm's GtLClaudeCodeBranches) over its records up to the line that starts at anOffset, the last one my activity applied: the stored session's read to the end also reads a last line without its newline, which the monitor does not read yet."

	| anEntries |
	anEntries := self storedSession readEntries.
	^ GtLClaudeCodeBranches
		records: (anEntries records select: [ :each | each offset <= anOffset ])
		entries: (anEntries entries select: [ :each | each record offset <= anOffset ])
]

{ #category : 'reading' }
GtLTranscript >> critical: aBlock [
	"The monitor reads into my activity under this lock, one chunk at a time (readWith:maxChunks:); a chat that reads my turns in another process takes it too. The lock order is the work session's mutex, then this lock, never the reverse: under this lock nothing takes the work session's mutex (a chat's source answers its status, capabilities and current run without it). I note the process that holds it, so that readWith:maxChunks: can refuse that process."

	^ access
		critical: [ | aPrevious |
			aPrevious := holder.
			holder := Processor activeProcess.
			aBlock ensure: [ holder := aPrevious ] ]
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
		object: [ self activity ];
		view: #gtTurnsFor:
]

{ #category : 'testing' }
GtLTranscript >> isCatchingUp [
	"Whether I stand for my file by the snapshot a workbench image persisted until I read the file up to its end, as after a restart of the workbench image."

	^ snapshot notNil and: [ self isCaughtUp not ]
]

{ #category : 'testing' }
GtLTranscript >> isCaughtUp [
	"Whether my activity holds my file up to its end: the offset of the last chunk applied, set under my lock with that chunk. Between reading a chunk and applying it I am not caught up, so my title and the snapshot to write are still the snapshot's. A file that is gone never catches up, so its snapshot stays."

	^ reader notNil
		and: [ file notNil
				and: [ file exists
						and: [ appliedOffset notNil and: [ file size - appliedOffset <= 0 ] ] ] ]
]

{ #category : 'branches' }
GtLTranscript >> isOnLatestBranch: anObject [
	"Whether a turn, a text or a tool call of my activity is on the latest branch of my file, the one Claude Code resumes; what a rewind or a retry left is not."

	^ (self objectsOffTheLatestBranch includes: anObject) not
]

{ #category : 'accessing' }
GtLTranscript >> lastReadAt [
	"When a read last read something, or nil."

	^ lastReadAt
]

{ #category : 'accessing' }
GtLTranscript >> longestApplyMs [
	"The longest time my lock was held to apply one chunk, the wait for the lock left out: what a chat may wait."

	^ longestApplyMs ifNil: [ 0 ]
]

{ #category : 'branches' }
GtLTranscript >> objectsOffTheLatestBranch [
	"The turns, texts and tool calls of my activity that a rewind or a retry left. The latest branch is found over the records my activity holds, as the monitor read them (a last line without its newline is not read yet), from my file read to its end through the stored session. Only the records are taken under my lock; the file is read and the branch found outside it, once after each change of the file or of my activity, and kept until the next."

	| aStamp theRecords anOffset theBranches theLeft |
	(self storedSession isNil or: [ file exists not ])
		ifTrue: [ ^ IdentitySet new ].
	self
		critical: [ aStamp := {file size.
					file modificationTime.
					self activity recordCount}.
			theRecords := builder branchRecords copy.
			anOffset := builder lastRecordOffset ].
	(branchMarks notNil and: [ branchMarks key = aStamp ])
		ifTrue: [ ^ branchMarks value ].
	theLeft := IdentitySet new.
	anOffset
		ifNotNil: [ theBranches := self branchesUpTo: anOffset.
			theRecords
				keysAndValuesDo: [ :anObject :aRecord | (theBranches isRecordOnLatestBranch: aRecord) ifFalse: [ theLeft add: anObject ] ] ].
	branchMarks := aStamp -> theLeft.
	^ theLeft
]

{ #category : 'printing' }
GtLTranscript >> printOn: aStream [
	aStream
		nextPutAll: 'Transcript ';
		nextPutAll: (file ifNil: [ '(no file yet)' ] ifNotNil: [ :aFile | aFile basename ]);
		nextPutAll: ' · ';
		print: self turns size;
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

{ #category : 'private' }
GtLTranscript >> readOnceWith: anAgentKind maxChunks: aCount [
	| aChunks isRead isRestart |
	file ifNil: [ ^ false ].
	anAgentKind ifNotNil: [ agentKind := anAgentKind ].
	reader
		ifNil: [ self
				reader: (anAgentKind
						ifNil: [ GtLSessionEntryReader claudeCodeOn: file ]
						ifNotNil: [ anAgentKind entryReaderFor: self ]) ].
	aChunks := 0.
	isRead := false.
	isRestart := false.
	[ aChunks < aCount
		and: [ | aBatch isApplied anOffset |
			aBatch := reader nextBatchMaxBytes: reader chunkSize.
			anOffset := reader offset.
			aBatch isRestart ifTrue: [ isRestart := true ].
			isApplied := self
					critical: [ | anApplied aStart |
						aStart := Time millisecondClockValue.
						anApplied := builder applyBatch: aBatch.
						appliedOffset := anOffset.
						longestApplyMs := self longestApplyMs
								max: Time millisecondClockValue - aStart.
						anApplied ].
			isApplied ] ]
		whileTrue: [ isRead := true.
			aChunks := aChunks + 1.
			Processor yield ].
	isRead ifFalse: [ ^ false ].
	lastReadAt := DateAndTime now.
	announcer
		announce: (GtLTranscriptRead new
				transcript: self;
				isRestart: isRestart;
				yourself).
	^ true
]

{ #category : 'reading' }
GtLTranscript >> readWith: anAgentKind maxChunks: aCount [
	"Called by the monitor, or by a tool that shows a transcript without a work session, which calls me itself as often as it wants to follow the file. Reads at most aCount chunks appended to my file into my activity, with the entry reader of anAgentKind (GtLAgentKind>>#entryReaderFor:), Claude Code's without one. Each chunk is read and decoded outside my lock and applied under it, so a chat waits for one apply at most. Reads are one at a time; a caller that holds my lock (critical:) must not read, so that is refused. Answers whether anything was read, and then announces it, saying whether the file was replaced."

	holder == Processor activeProcess
		ifTrue: [ ^ self
				error: 'A transcript is never read while its lock is held (critical:): read first, then take the lock' ].
	^ reading critical: [ self readOnceWith: anAgentKind maxChunks: aCount ]
]

{ #category : 'accessing' }
GtLTranscript >> reader [
	"My file's entry reader (gt4llm's GtLSessionEntryReader), made at the first read by the agent kind (GtLAgentKind>>#entryReaderFor:); nil before."

	^ reader
]

{ #category : 'accessing' }
GtLTranscript >> reader: anEntryReader [
	"The entry reader of my file, before the first read: readWith:maxChunks: makes the agent kind's; a caller may give its own, such as one with small chunks."

	reader := anEntryReader.
	builder := (GtLAgentActivityBuilder on: builder activity)
			transcript: self;
			yourself
]

{ #category : 'gt-extensions' }
GtLTranscript >> readingRows [
	^ {'File' -> file.
		'Exists' -> self exists.
		'Read' -> self progressText.
		'Caught up' -> self isCaughtUp.
		'Reader' -> reader.
		'Turns' -> self turns size.
		'Records' -> self activity recordCount.
		'Malformed lines' -> self activity malformedLines.
		'Last read' -> lastReadAt.
		'Longest apply under the lock (ms)' -> self longestApplyMs.
		'Snapshot read back' -> snapshot.
		'Snapshot in use'
			-> ((snapshot notNil and: [ self isCaughtUp not ])
					ifTrue: [ 'the one read back, until the file is read to its end' ]
					ifFalse: [ 'the activity''s own' ]).
		'Activity' -> self activity}
]

{ #category : 'initialization' }
GtLTranscript >> setFile: aFileOrNil [
	file := aFileOrNil.
	builder := (GtLAgentActivityBuilder
			on: (GtLAgentActivity new
					transcript: self;
					yourself))
			transcript: self;
			yourself.
	access := Mutex new.
	reading := Mutex new.
	announcer := Announcer new
]

{ #category : 'accessing' }
GtLTranscript >> snapshot [
	"What a workbench image persisted of my activity (session.json's activity key), or nil."

	^ snapshot
]

{ #category : 'accessing' }
GtLTranscript >> snapshot: aDictionaryOrNil [
	snapshot := aDictionaryOrNil
]

{ #category : 'converting' }
GtLTranscript >> snapshotToWrite [
	"What session.json keeps of my activity: the snapshot read back until I read my file up to its end, then my activity's own; nil before I read anything of a file whose snapshot I do not have."

	self isCatchingUp ifTrue: [ ^ snapshot ].
	^ reader ifNotNil: [ self activity snapshot ]
]

{ #category : 'subagents' }
GtLTranscript >> storedSession [
	"gt4llm's stored session of my file, made by the agent kind I am read with (GtLAgentKind>>#storedSessionOn:), Claude Code's before a read, as the entry reader: a GtLClaudeCodeStoredSession, made from the file without reading a store, taken when a view needs what only the whole file and its subagents' files tell: the latest branch, a subagent's content, the tokens with subagents. Nil without a file, and for an agent kind without one. Only the one of my agent kind is kept, so a view that asks before my first read (a work session read back at a restart) never keeps Claude Code's for a Codex rollout."

	file ifNil: [ ^ nil ].
	agentKind ifNil: [ ^ GtLClaudeCodeStoredSession on: file ].
	^ storedSession ifNil: [ storedSession := agentKind storedSessionOn: file ]
]

{ #category : 'subagents' }
GtLTranscript >> subagentCallsWithoutSidecar [
	"The subagent calls whose file is gone (Claude Code deletes them after its cleanup period): their tokens are not in tokensByModelWithSubagents."

	^ self storedSession
		ifNil: [ #() ]
		ifNotNil: [ :aSession | aSession subagentCallsWithoutSidecar ]
]

{ #category : 'accessing' }
GtLTranscript >> subagentEntriesByAgentOfCall: aToolUseId [
	"subagentEntriesOfCall: with the subagent that wrote each entry: its file (gt4llm's GtLClaudeCodeSubagentSession) -> the entry, and nil -> the entry for an inline side chain, which names no file."

	| theSessions |
	theSessions := self subagentSessionsOfCall: aToolUseId.
	theSessions
		ifNotEmpty: [ ^ theSessions
				flatCollect: [ :aSession | aSession readEntries conversationEntries collect: [ :each | aSession -> each ] ] ].
	^ (self subagentEntriesOfCall: aToolUseId) collect: [ :each | nil -> each ]
]

{ #category : 'subagents' }
GtLTranscript >> subagentEntriesOfCall: aToolUseId [
	"What the subagents of a call did: the entries of their own files, else of its inline side chain in my file (older Claude Code); empty when neither is there. Both are shown as a plain view of a conversation shows them (gt4llm's GtLSessionEntries>>#isConversationEntry:)."

	| theSessions |
	theSessions := self subagentSessionsOfCall: aToolUseId.
	theSessions
		ifNotEmpty: [ ^ theSessions flatCollect: [ :each | each readEntries conversationEntries ] ].
	^ self storedSession
		ifNil: [ #() ]
		ifNotNil: [ :aSession | 
			| anEntries |
			anEntries := aSession readEntries.
			(anEntries subagentEntriesOfCall: aToolUseId)
				select: [ :each | anEntries isConversationEntry: each ] ]
]

{ #category : 'subagents' }
GtLTranscript >> subagentSessionsOfCall: aToolUseId [
	"The files of the subagent a call started (one for an Agent call, a workflow's several), empty when there are none."

	^ self storedSession
		ifNil: [ #() ]
		ifNotNil: [ :aSession | aSession subagentSessionsOfCall: aToolUseId ]
]

{ #category : 'accessing' }
GtLTranscript >> title [
	"The agent's title: from the snapshot of the last workbench image until I read my file up to its end."

	^ self isCatchingUp
		ifTrue: [ snapshot at: 'title' ifAbsent: [ self activity title ] ]
		ifFalse: [ self activity title ]
]

{ #category : 'subagents' }
GtLTranscript >> tokensByModelWithSubagents [
	"The tokens of the conversation with its subagents, per model, as Claude Code's session totals count them: the main conversation's requests, its inline side chains and every subagent file's own requests, nested ones too, each request once. Nil for another format than Claude Code's."

	^ self storedSession
		ifNotNil: [ :aSession | aSession tokenCountsByModelWithSubagents ]
]

{ #category : 'accessing' }
GtLTranscript >> turns [
	^ self activity turns
]
