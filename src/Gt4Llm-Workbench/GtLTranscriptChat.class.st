"
I am the chat of a transcript ({{gtClass:GtLTranscript}}) through its life: gt4llm's {{gtClass:GtLSessionChat}} of its file, grown with each batch the transcript applies, under its lock. I hold the chat weakly, or keep it while its conversation is the one its work session's Chat follows ({{gtMethod:GtLTranscriptChat>>#keepsChat:}}), with the run of its conversation ({{gtMethod:GtLTranscriptChat>>#run:}}) and the agent kind its work session runs, for a chat asked for before the transcript's first read ({{gtMethod:GtLTranscriptChat>>#chatShownWith:ofAgentKind:}}).

A chat asked for after the transcript read part of its file has to catch up with what was read. In the UI process, or for the chat a read keeps, that is never done in the asking process: an empty chat with the run stands for it, and says that the file is read for it ({{gtMethod:GtLTranscriptChat>>#isBuilding}}), while a background process makes the chat ({{gtMethod:GtLTranscriptChat>>#buildInTheBackground}}). It reads the file with the chat's own reader without the transcript's reading mutex, takes the mutex only for the last part, one build at a time, and holds the chat until it is asked for, so that it lives until a view shows it, but for a few ticks of the monitor at most ({{gtMethod:GtLTranscriptChat class>>#madeChatTicksLimit}}), so that a view closed before it was made leaves nothing held, or until another conversation of its work session is the current one ({{gtMethod:GtLTranscriptChat>>#keepsChat:}}); a build that failed says why ({{gtMethod:GtLTranscriptChat>>#buildError}}) and is tried again only a few times ({{gtMethod:GtLTranscriptChat class>>#buildFailuresLimit}}); then the transcript's next read (or, without a monitor, the announcement of a {{gtClass:GtLTranscriptRead}}) shows it. So the monitor's tick never waits for a catch-up, with or without a monitor the chat is made, and a chat asked for in another process is made there.
"
Class {
	#name : 'GtLTranscriptChat',
	#superclass : 'Object',
	#instVars : [
		'transcript',
		'weakChat',
		'keptChat',
		'keepsChat',
		'run',
		'agentKind',
		'placeholder',
		'builder',
		'hasNewChat',
		'buildError',
		'madeChat',
		'buildLock',
		'buildFailures',
		'madeChatTicks'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLTranscriptChat class >> buildFailuresLimit [
	"How many failed builds in a row I try before I wait for the transcript to read its file again (buildInTheBackground)."

	^ 3
]

{ #category : 'accessing' }
GtLTranscriptChat class >> buildPriority [
	"Below the workbench monitor's priority (GtLWorkbenchSettings>>#backgroundPriority's default), so that a chat made in the background never delays a tick, its hooks or its probes, and above nothing the user waits for."

	^ Processor userBackgroundPriority - 11
]

{ #category : 'accessing' }
GtLTranscriptChat class >> finishPriority [
	"The priority of a build while it holds the transcript's reading mutex (finish:): the workbench monitor's (GtLWorkbenchSettings>>#backgroundPriority's default), so that the monitor's read never waits behind other work at that priority."

	^ Processor userBackgroundPriority - 10
]

{ #category : 'accessing' }
GtLTranscriptChat class >> madeChatTicksLimit [
	"How many reads that do not keep my chat (keepsChat:, every tick of the monitor) a chat made in the background stays held while nothing asks for it (madeChat): the view that asked for it asks again once the transcript announces it, a few seconds at most; a view closed meanwhile asks no more, and the chat is let go."

	^ 10
]

{ #category : 'instance creation' }
GtLTranscriptChat class >> on: aTranscript [
	^ self new setTranscript: aTranscript
]

{ #category : 'accessing' }
GtLTranscriptChat >> buildError [
	"The error of the last background build that failed, or nil; the next request builds again."

	^ buildError
]

{ #category : 'building' }
GtLTranscriptChat >> buildInTheBackground [
	"Makes my chat in a background process below the monitor's priority (buildPriority), one at a time whoever asks (the monitor's read, the UI), under my build lock: it catches up with the transcript's reader without the reading mutex (catchUp:), so that no read waits for it, and takes the mutex only for the last part (finish:), at the monitor's priority (finishPriority), so that work at the monitor's priority never leaves the mutex held. A build that failed is not started again after buildFailuresLimit failures, until my transcript reads its file again (reset); its error is shown (GtLWorkSessionChatRun>>#noticeIn:)."

	self buildLock
		critical: [ | aProcess |
			builder ifNotNil: [ ^ self ].
			(buildFailures ifNil: [ 0 ]) >= self class buildFailuresLimit
				ifTrue: [ ^ self ].
			aProcess := [ [ | aChat |
				aChat := self newChat.
				self catchUp: aChat.
				Processor activeProcess priority: self class finishPriority.
				self finish: aChat.
				buildError := nil ]
					on: Error
					do: [ :anError | 
						buildFailures := (buildFailures ifNil: [ 0 ]) + 1.
						buildError := [ anError printString ] on: Error do: [ :e | 'an error' ] ].
				builder := nil ] newProcess.
			aProcess
				priority: self class buildPriority;
				name: 'Agent Workbench: the chat of ' , transcript printString.
			builder := aProcess.
			aProcess resume ]
]

{ #category : 'building' }
GtLTranscriptChat >> buildLock [
	"The lock under which a build starts, so that two askers never start two (buildInTheBackground)."

	^ buildLock ifNil: [ buildLock := Mutex new ]
]

{ #category : 'building' }
GtLTranscriptChat >> catchUp: aChat [
	"Reads into aChat with its own reader up to where the transcript's reader is; nothing else knows aChat yet, so this takes no reading mutex, and finish: reads under it only what the transcript read meanwhile."

	[ transcript readerOffset > aChat readOffset ]
		whileTrue: [ (aChat readUpTo: transcript readerOffset) = 0 ifTrue: [ ^ self ] ]
]

{ #category : 'accessing' }
GtLTranscriptChat >> chat [
	"The chat of my transcript's file as the Chat shows it. Made the first time it is asked for: at once when the transcript has read nothing yet, or when asked outside the UI process (make); asked for in the UI process after the transcript read part of its file, a background process makes it and meanwhile an empty chat stands for it (placeholder)."

	| aChat |
	aChat := self liveChat
			ifNil: [ (transcript hasReadSomething and: [ BlUniverse default isUIProcess ])
					ifTrue: [ ^ self chatWhileItIsMade ]
					ifFalse: [ self make ] ].
	madeChat := nil.
	^ aChat
]

{ #category : 'accessing' }
GtLTranscriptChat >> chatShownWith: aRun ofAgentKind: anAgentKind [
	"The chat a work session's Chat shows, with the run of its conversation, made for anAgentKind when the transcript was not read yet (it knows its agent kind only from its first read)."

	agentKind := anAgentKind.
	self run: aRun.
	^ self chat
]

{ #category : 'accessing' }
GtLTranscriptChat >> chatWhileItIsMade [
	"What stands for my chat while a background process makes it (buildInTheBackground): my chat once it is made, else the placeholder. The UI process asks this way (chat), so that it never waits for a catch-up."

	self liveChat
		ifNotNil: [ :aChat | 
			madeChat := nil.
			^ aChat ].
	self buildInTheBackground.
	^ self placeholder
]

{ #category : 'building' }
GtLTranscriptChat >> finish: aChat [
	"Under the transcript's reading mutex: reads the rest into aChat, or makes the chat again when the transcript's reader went back (a replaced file), installs it, and announces it; a chat made meanwhile by another asker stays, and nothing is announced. A chat made reads its sub-agents' files once, after the mutex and outside its lock (GtLTranscript>>#refreshSubagentsOfChat)."

	| aFinished isMade |
	isMade := false.
	aFinished := transcript
			readingCritical: [ self liveChat
					ifNil: [ | aChecked |
						aChecked := aChat readOffset > transcript readerOffset
								ifTrue: [ self newChat ]
								ifFalse: [ aChat ].
						aChecked readUpTo: transcript readerOffset.
						hasNewChat := true.
						madeChat := aChecked.
						madeChatTicks := 0.
						isMade := true.
						self install: aChecked ] ].
	isMade
		ifTrue: [ transcript refreshSubagentsOfChat.
			transcript announceChatMade ].
	^ aFinished
]

{ #category : 'gt-extensions' }
GtLTranscriptChat >> gtChatFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Chat';
		priority: 10;
		items: [ {'Chat' -> self liveChat.
				'Kept' -> self keepsChat.
				'Run' -> run.
				'Agent kind for a chat before the first read' -> agentKind.
				'Being made in the background' -> self isBuilding.
				'Stands for it meanwhile' -> placeholder.
				'Last build error' -> buildError} ];
		column: 'What'
			text: [ :each | each key ]
			width: 260;
		column: 'Value' text: [ :each | each value ifNil: [ '' ] ];
		send: [ :each | each value ]
]

{ #category : 'building' }
GtLTranscriptChat >> install: aChat [
	weakChat at: 1 put: aChat.
	self keepsChat ifTrue: [ keptChat := aChat ].
	placeholder := nil.
	^ aChat
]

{ #category : 'testing' }
GtLTranscriptChat >> isBuilding [
	"Whether a background process makes my chat (buildInTheBackground)."

	^ builder notNil
]

{ #category : 'accessing' }
GtLTranscriptChat >> keepsChat [
	^ keepsChat = true
]

{ #category : 'accessing' }
GtLTranscriptChat >> keepsChat: aBoolean [
	"Whether I keep my chat: while my conversation is the current one of its work session, the one its Chat follows (GtLWorkSession>>#readTranscriptOf:maxChunks:), the next read has my chat made if I have none (noteRead), and I keep it; else I hold it weakly. When my conversation stops being the current one, a chat made in the background and not asked for yet is let go too, and the run forgets the turn of a prompt it was waiting for (GtLWorkSessionChatRun>>#forgetPendingTurn), so that nothing keeps the chat of an earlier conversation. A chat made in the background for an earlier conversation, which a view asked for, is held until that view asks again (madeChat), as the monitor tells me every tick that I do not keep my chat, but for madeChatTicksLimit of those ticks at most, so that a view closed before the chat was made leaves nothing held."

	| wasKept |
	wasKept := self keepsChat.
	keepsChat := aBoolean.
	keptChat := aBoolean ifTrue: [ self liveChat ] ifFalse: [ nil ].
	(wasKept and: [ aBoolean not ])
		ifTrue: [ madeChat := nil.
			run ifNotNil: [ :aRun | aRun forgetPendingTurn ] ].
	(aBoolean not and: [ madeChat notNil ])
		ifTrue: [ madeChatTicks := (madeChatTicks ifNil: [ 0 ]) + 1.
			madeChatTicks > self class madeChatTicksLimit ifTrue: [ madeChat := nil ] ]
]

{ #category : 'accessing' }
GtLTranscriptChat >> liveChat [
	"The chat I grow, or nil: none was asked for, or the one of an earlier conversation is gone with the views that showed it. A chat made in the background is held until it is asked for (madeChat), so that it lives until a view shows it."

	^ keptChat ifNil: [ weakChat first ifNil: [ madeChat ] ]
]

{ #category : 'building' }
GtLTranscriptChat >> make [
	"Makes my chat in the asking process: it catches up with what my transcript read without the reading mutex (catchUp:), so that the transcript's reads do not wait for it, and reads the last part under the mutex (finish:)."

	| aChat |
	aChat := self newChat.
	self catchUp: aChat.
	^ self finish: aChat
]

{ #category : 'building' }
GtLTranscriptChat >> newChat [
	"An empty chat of my transcript's file that grows with its batches, locked with it, with my run: on gt4llm's stored session of the file when the agent kind has one (GtLSessionChat class>>#growingOn:, Claude Code), else on the agent kind's entry reader of the file, named by it (GtLSessionChat class>>#growingWith:, Codex); without a file, a chat of no entries. The agent kind is the transcript's, else the one its work session gave (chatShownWith:ofAgentKind:)."

	| aKind aChat |
	aKind := transcript agentKind ifNil: [ agentKind ].
	aChat := transcript file
			ifNil: [ GtLSessionChat on: GtLSessionEntries new ]
			ifNotNil: [ (transcript storedSessionOfAgentKind: aKind)
					ifNil: [ aKind
							ifNil: [ GtLSessionChat on: GtLSessionEntries new ]
							ifNotNil: [ (GtLSessionChat growingWith: (aKind entryReaderFor: transcript))
									agentName: aKind label;
									yourself ] ]
					ifNotNil: [ :aSession | GtLSessionChat growingOn: aSession ] ].
	aChat lock: transcript.
	run ifNotNil: [ :aRun | aChat run: aRun ].
	^ aChat
]

{ #category : 'reading' }
GtLTranscriptChat >> noteRead [
	"Called by each read of my transcript, under its reading mutex, before it reads: has the chat a read keeps made (keepsChat:), at once when nothing was read yet, else in the background. Answers whether a background build finished since the last read, which counts as a read, so the monitor announces it and the Chat shows the chat."

	| isNew |
	(self keepsChat and: [ self liveChat isNil ])
		ifTrue: [ transcript hasReadSomething
				ifTrue: [ self buildInTheBackground ]
				ifFalse: [ self install: self newChat ] ].
	isNew := hasNewChat.
	hasNewChat := false.
	^ isNew
]

{ #category : 'building' }
GtLTranscriptChat >> placeholder [
	"An empty chat with my run, which stands for my chat while a background process makes it: its run says that the file is read for it (GtLWorkSessionChatRun>>#noticeIn:)."

	^ placeholder
		ifNil: [ placeholder := (GtLSessionChat on: GtLSessionEntries new)
					lock: transcript;
					yourself.
			run ifNotNil: [ :aRun | placeholder run: aRun ].
			placeholder ]
]

{ #category : 'printing' }
GtLTranscriptChat >> printOn: aStream [
	aStream
		nextPutAll: 'chat of ';
		print: transcript
]

{ #category : 'reading' }
GtLTranscriptChat >> reset [
	"My transcript reads its file again with another reader: my chat is forgotten and made again when asked for, and a build that failed may be tried again."

	weakChat at: 1 put: nil.
	keptChat := nil.
	madeChat := nil.
	buildFailures := 0.
	buildError := nil
]

{ #category : 'accessing' }
GtLTranscriptChat >> run [
	"The run my chat shows the facts of (a GtLSessionChatRun), as the owner of my conversation gave it (run:), or nil."

	^ run
]

{ #category : 'accessing' }
GtLTranscriptChat >> run: aRun [
	"The run of my conversation's chat: the chat I hold takes it, and so do the placeholder and one I make later."

	run := aRun.
	aRun ifNil: [ ^ self ].
	{self liveChat.
		placeholder}
		do: [ :aChat | (aChat notNil and: [ aChat run ~~ aRun ]) ifTrue: [ aChat run: aRun ] ]
]

{ #category : 'initialization' }
GtLTranscriptChat >> setTranscript: aTranscript [
	transcript := aTranscript.
	weakChat := WeakArray new: 1.
	keepsChat := false.
	hasNewChat := false
]

{ #category : 'accessing' }
GtLTranscriptChat >> transcript [
	^ transcript
]
