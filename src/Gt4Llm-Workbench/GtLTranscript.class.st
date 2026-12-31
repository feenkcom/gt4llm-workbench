"
I am the transcript of one agent conversation: its JSONL file, how much of the file was read, and the chat and the activity of facts built from it.

The monitor reads me as the file grows ({{gtMethod:GtLTranscript>>#readWith:maxChunks:}}). The agent kind makes gt4llm's entry reader for the agent's format ({{gtClass:GtLSessionEntryReader}}, {{gtMethod:GtLAgentKind>>#entryReaderFor:}}). The reader reads the appended chunks into entries, and a {{gtClass:GtLAgentActivityBuilder}} applies them to my {{gtClass:GtLAgentActivity}}. A file that was replaced or got shorter is read again from its start. After each read that found something I announce a {{gtClass:GtLTranscriptRead}}.

The same entries grow my chat, gt4llm's {{gtClass:GtLSessionChat}} ({{gtMethod:GtLTranscript>>#chat}}), whose turns every view reads: it locks with me ({{gtMethod:GtLSessionChat>>#lock:}}), so each batch applies to the activity and the chat under the same lock. Its life is held by a {{gtClass:GtLTranscriptChat}} ({{gtMethod:GtLTranscript>>#transcriptChat}}): which chat, its run, whether it is kept, and how a chat asked for after the first reads catches up with them without delaying the monitor's tick.

Rules:
- A Chat reads my turns or my chat in another process, under my lock ({{gtMethod:GtLTranscript>>#critical:}}). Each chunk is read and decoded outside the lock and only applied under it, so a Chat waits for one apply at most. Reads run one at a time, and I refuse a read from a process that holds my lock.
- After the workbench image restarts, the snapshot it persisted (the activity key of session.json) stands for my activity until I have read the file to its end ({{gtMethod:GtLTranscript>>#isCatchingUp}}). A file that is gone never catches up, so its snapshot stays.
- Another file is another transcript: a conversation replaces me whole, never only my file.
- Some facts need the whole file and the subagents' files (the tokens with subagents): I read them through gt4llm's stored session of my file ({{gtMethod:GtLTranscript>>#storedSession}}, {{gtMethod:GtLAgentKind>>#storedSessionOn:}}), only when a view asks, never on a monitor tick. Only Claude Code has one; for another format these facts come from its entries alone.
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
		'agentKind',
		'transcriptChat'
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

{ #category : 'accessing' }
GtLTranscript >> agentKind [
	"The agent kind I was read with (readWith:maxChunks:), or nil before my first read."

	^ agentKind
]

{ #category : 'chat' }
GtLTranscript >> announceChatMade [
	"My chat was made (GtLTranscriptChat>>#finish:): the conversation of my work session whose transcript I am notes the cancels its runs kept meanwhile (GtLAgentConversation>>#noteCancelsKeptIn:); those that follow my reads hear it as one, and so do the views of my work session (an #activity change), such as the Last answer, which waited for it (GtLWorkSessionChatSource>>#lastAnswerSignature)."

	self activity workSession
		ifNotNil: [ :aWorkSession | 
			self liveChat
				ifNotNil: [ :aChat | 
					((aWorkSession agent
						ifNil: [ #() ]
						ifNotNil: [ :anAgent | anAgent conversations ])
						detect: [ :each | each transcript == self ]
						ifNone: [ nil ])
						ifNotNil: [ :aConversation | aConversation noteCancelsKeptIn: aChat ] ] ].
	announcer
		announce: (GtLTranscriptRead new
				transcript: self;
				isRestart: false;
				yourself).
	self activity workSession
		ifNotNil: [ :aWorkSession | aWorkSession announceAspect: #activity ]
]

{ #category : 'announcing' }
GtLTranscript >> announcer [
	^ announcer ifNil: [ announcer := Announcer new ]
]

{ #category : 'chat' }
GtLTranscript >> chat [
	"The chat of my file as the workbench Chat shows it (gt4llm's GtLSessionChat), grown with each batch I apply, under my lock (critical:): GtLTranscriptChat>>#chat says when it is made and what stands for it meanwhile."

	^ self transcriptChat chat
]

{ #category : 'chat' }
GtLTranscript >> chatBuildError [
	"What went wrong when my chat was last made in the background, or nil (GtLTranscriptChat>>#buildError)."

	^ self transcriptChat buildError
]

{ #category : 'chat' }
GtLTranscript >> chatRun [
	"The run my chat shows the facts of: GtLTranscriptChat>>#run."

	^ self transcriptChat run
]

{ #category : 'chat' }
GtLTranscript >> chatRun: aRun [
	self transcriptChat run: aRun
]

{ #category : 'chat' }
GtLTranscript >> chatShownWith: aRun ofAgentKind: anAgentKind [
	"The chat a work session's Chat shows (GtLWorkSession>>#sessionChat): GtLTranscriptChat>>#chatShownWith:ofAgentKind:."

	^ self transcriptChat chatShownWith: aRun ofAgentKind: anAgentKind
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
	self liveChat ifNil: [ ^ aView empty ].
	^ aView forward
		title: 'Turns';
		priority: 20;
		question: 'Which turns does the chat of the transcript show?';
		object: [ self liveChat ];
		view: #gtTurnsFor:
]

{ #category : 'reading' }
GtLTranscript >> hasReadSomething [
	^ self readerOffset > 0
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

{ #category : 'chat' }
GtLTranscript >> isMakingItsChat [
	"Whether a background process makes my chat (GtLTranscriptChat>>#isBuilding)."

	^ self transcriptChat isBuilding
]

{ #category : 'chat' }
GtLTranscript >> keepsChat [
	^ self transcriptChat keepsChat
]

{ #category : 'chat' }
GtLTranscript >> keepsChat: aBoolean [
	"Whether I keep my chat: GtLTranscriptChat>>#keepsChat:."

	self transcriptChat keepsChat: aBoolean
]

{ #category : 'accessing' }
GtLTranscript >> lastReadAt [
	"When a read last read something, or nil."

	^ lastReadAt
]

{ #category : 'chat' }
GtLTranscript >> liveChat [
	^ self transcriptChat liveChat
]

{ #category : 'accessing' }
GtLTranscript >> longestApplyMs [
	"The longest time my lock was held to apply one chunk, the wait for the lock left out: what a chat may wait."

	^ longestApplyMs ifNil: [ 0 ]
]

{ #category : 'printing' }
GtLTranscript >> printOn: aStream [
	aStream
		nextPutAll: 'Transcript ';
		nextPutAll: (file ifNil: [ '(no file yet)' ] ifNotNil: [ :aFile | aFile basename ]);
		nextPutAll: ' · ';
		print: self activity recordCount;
		nextPutAll: ' records · ';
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
	"Reads the chunks, then has my chat's stored session read its sub-agents' files again when they can have changed (GtLSessionChat>>#refreshSubagentSessions), outside my lock, so that a view that counts or names them reads no file. Answers whether anything was read, or the sub-agents differ; then announces it."

	| aChunks isRead isRestart |
	file ifNil: [ ^ false ].
	anAgentKind ifNotNil: [ agentKind := anAgentKind ].
	reader
		ifNil: [ self
				reader: (anAgentKind
						ifNil: [ GtLSessionEntryReader claudeCodeOn: file ]
						ifNotNil: [ anAgentKind entryReaderFor: self ]) ].
	aChunks := 0.
	isRead := self transcriptChat noteRead.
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
						self liveChat ifNotNil: [ :aChat | aChat addBatch: aBatch ].
						appliedOffset := anOffset.
						longestApplyMs := self longestApplyMs
								max: Time millisecondClockValue - aStart.
						anApplied ].
			isApplied ] ]
		whileTrue: [ isRead := true.
			aChunks := aChunks + 1.
			Processor yield ].
	self refreshSubagentsOfChat ifTrue: [ isRead := true ].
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
	"The entry reader of my file, before the first read: readWith:maxChunks: makes the agent kind's; a caller may give its own, such as one with small chunks. A chat made before any read grows with the reads that follow; one made after reads of another reader is made again when asked for (GtLTranscriptChat>>#reset)."

	| hadRead |
	hadRead := self hasReadSomething.
	reader := anEntryReader.
	builder := GtLAgentActivityBuilder on: builder activity.
	hadRead ifTrue: [ self transcriptChat reset ]
]

{ #category : 'reading' }
GtLTranscript >> readerOffset [
	"How far my reader read my file, 0 before my first read."

	^ reader ifNil: [ 0 ] ifNotNil: [ :aReader | aReader offset ]
]

{ #category : 'reading' }
GtLTranscript >> readingCritical: aBlock [
	"Runs aBlock while no read of mine runs (readWith:maxChunks:), as my chat does to catch up with my reader."

	^ reading critical: aBlock
]

{ #category : 'gt-extensions' }
GtLTranscript >> readingRows [
	^ {'File' -> file.
		'Exists' -> self exists.
		'Read' -> self progressText.
		'Caught up' -> self isCaughtUp.
		'Reader' -> reader.
		'Records' -> self activity recordCount.
		'Malformed lines' -> self activity malformedLines.
		'Last read' -> lastReadAt.
		'Longest apply under the lock (ms)' -> self longestApplyMs.
		'Snapshot read back' -> snapshot.
		'Snapshot in use'
			-> ((snapshot notNil and: [ self isCaughtUp not ])
					ifTrue: [ 'the one read back, until the file is read to its end' ]
					ifFalse: [ 'the activity''s own' ]).
		'Activity' -> self activity.
		'Chat' -> self liveChat.
		'Chat kept'
			-> (self keepsChat
					ifTrue: [ 'yes: the conversation the Chat follows' ]
					ifFalse: [ 'held weakly, while a view shows it' ])}
]

{ #category : 'private' }
GtLTranscript >> refreshSubagentsOfChat [
	"Outside my lock: my chat's stored session reads its sub-agents' files again when they can have changed (GtLSessionChat>>#refreshSubagentSessions). Answers whether they differ; a file removed meanwhile is read at the next tick."

	^ self liveChat
		ifNil: [ false ]
		ifNotNil: [ :aChat | 
			[ aChat refreshSubagentSessions ]
				on: FileSystemError
				do: [ :anError | anError return: false ] ]
]

{ #category : 'initialization' }
GtLTranscript >> setFile: aFileOrNil [
	file := aFileOrNil.
	builder := GtLAgentActivityBuilder
			on: (GtLAgentActivity new
					transcript: self;
					yourself).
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

{ #category : 'accessing' }
GtLTranscript >> storedSessionOfAgentKind: anAgentKind [
	"gt4llm's stored session of my file for anAgentKind: mine (storedSession) for my own agent kind or for none; else anAgentKind's, which I do not keep. Nil when the agent kind has none."

	(anAgentKind isNil or: [ anAgentKind == agentKind ])
		ifTrue: [ ^ self storedSession ].
	file ifNil: [ ^ nil ].
	^ anAgentKind storedSessionOn: file
]

{ #category : 'subagents' }
GtLTranscript >> subagentCallsWithoutSidecar [
	"The subagent calls whose file is gone (Claude Code deletes them after its cleanup period): their tokens are not in tokensByModelWithSubagents."

	^ self storedSession
		ifNil: [ #() ]
		ifNotNil: [ :aSession | aSession subagentCallsWithoutSidecar ]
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

{ #category : 'chat' }
GtLTranscript >> transcriptChat [
	"The holder of my file's chat through its life (GtLTranscriptChat): which chat, its run, whether it is kept, and how one asked for after my first reads catches up; made lazily, so that a transcript of a workbench image that loaded this code has one too."

	^ transcriptChat ifNil: [ transcriptChat := GtLTranscriptChat on: self ]
]

{ #category : 'chat' }
GtLTranscript >> transcriptChat: aTranscriptChat [
	"Holds my chat with aTranscriptChat, before my chat is asked for: an example gives me one that fails (GtLFailingTranscriptChat)."

	transcriptChat := aTranscriptChat
]
