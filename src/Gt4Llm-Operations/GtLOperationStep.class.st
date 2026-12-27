"
I am a step of a plan while its operation runs it: what an action's check, undo and change work with.

An action ({{gtClass:GtLAction}}) gets me in checkIn:, compensationIn: and performIn:. My protocol:
- the host and its files: {{gtMethod:GtLOperationStep>>#host}}, {{gtMethod:GtLOperationStep>>#fileAt:}};
- commands ({{gtClass:GtLCommand}}) through the host, traced in my step record ({{gtClass:GtLStepRecord}}): {{gtMethod:GtLOperationStep>>#run:}}, {{gtMethod:GtLOperationStep>>#spawn:}}, {{gtMethod:GtLOperationStep>>#runLong:exitCodeFile:timeout:progress:}};
- processes: {{gtMethod:GtLOperationStep>>#own:}} makes a process my operation's until the commit point (a cancel stops it at once, the undo stops it), {{gtMethod:GtLOperationStep>>#release:}} hands it over;
- waits and cancel: {{gtMethod:GtLOperationStep>>#waitUntil:timeout:}}, {{gtMethod:GtLOperationStep>>#checkCancel}}; the waits of an undo are not cancelled;
- what the step says: message:, note:, decided:, {{gtMethod:GtLOperationStep>>#failWith:}}, and {{gtMethod:GtLOperationStep>>#progress:of:unit:}}, announced at most every 500 ms;
- outputs: {{gtMethod:GtLOperationStep>>#output:put:}} (journaled), {{gtMethod:GtLOperationStep>>#secretOutput:put:}} (only its name is journaled), {{gtMethod:GtLOperationStep>>#outputOf:}} (an earlier step's output);
- {{gtMethod:GtLOperationStep>>#addCompensation:}}, which refines the undo while I run and is journaled at once, and {{gtMethod:GtLOperationStep>>#runChild:on:request:within:}}.

My read-only copy has the read-only host: checks and undos are decided on it. My state comes from my operation's events, and a {{gtClass:GtLStepRun}} tells it, live or read back.
"
Class {
	#name : 'GtLOperationStep',
	#superclass : 'Object',
	#instVars : [
		'operation',
		'planStep',
		'host',
		'record',
		'message',
		'outputs',
		'secretOutputNames',
		'done',
		'total',
		'unit',
		'ownedProcesses',
		'checkFindings',
		'leftovers'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLOperationStep class >> operation: anOperation planStep: aPlanStep [
	^ self new setOperation: anOperation planStep: aPlanStep
]

{ #category : 'undo' }
GtLOperationStep >> addCompensation: anAction [
	^ operation recordCompensation: anAction step: self index refined: true
]

{ #category : 'ending' }
GtLOperationStep >> addEndAction: aBlock [
	^ operation addEndAction: aBlock
]

{ #category : 'waiting' }
GtLOperationStep >> checkCancel [
	(operation isCancelRequested and: [ operation isCompensating not ])
		ifTrue: [ GtLOperationCancelled signal: 'cancelled' ]
]

{ #category : 'accessing' }
GtLOperationStep >> checkMemo [
	"What the check of my action found that its perform takes over (such as a render it made), nil else. It is kept in checkFindings, a dictionary made once with me (setOperation:planStep:) that my read-only copy, which the check gets, shares with me: a slot of its own would be the copy's alone. A Check now, made on a step of its own, never hands its finding to the run."

	^ checkFindings at: #memo ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLOperationStep >> checkMemo: anObject [
	checkFindings at: #memo put: anObject
]

{ #category : 'tracing' }
GtLOperationStep >> decided: aString [
	message := aString.
	record decided: aString.
	operation announceProgress
]

{ #category : 'private' }
GtLOperationStep >> endMessage: aString [
	"The message my end line keeps, a failure's included, so what I say is what was journaled; no trace entry."

	message := aString
]

{ #category : 'accessing' }
GtLOperationStep >> environment [
	^ operation environment
]

{ #category : 'processes' }
GtLOperationStep >> exitCodeAt: anExitLocation [
	"The exit code a long command wrote, or nil while the file is missing or not written yet."

	^ [ (host readJson: (self fileAt: anExitLocation))
		ifNotNil: [ :aValue | aValue isInteger ifTrue: [ aValue ] ifFalse: [ nil ] ] ]
		on: Error
		do: [ :anError | anError return: nil ]
]

{ #category : 'tracing' }
GtLOperationStep >> failWith: aString [
	^ self error: aString
]

{ #category : 'processes' }
GtLOperationStep >> failureText: aString exitCode: anExitCode of: aCommand [
	"aString with the exit code, before a pointer to a log that ends it (' (see …)'); 127 is the shell's program not found."

	| aText aPointer anIndex |
	anIndex := (aString endsWith: ')')
			ifTrue: [ aString indexOfSubCollection: ' (see ' ]
			ifFalse: [ 0 ].
	aText := anIndex > 0
			ifTrue: [ aString first: anIndex - 1 ]
			ifFalse: [ aString ].
	aPointer := anIndex > 0
			ifTrue: [ aString allButFirst: anIndex - 1 ]
			ifFalse: [ '' ].
	^ aText , ' with exit code ' , anExitCode printString
		, (anExitCode = 127
				ifTrue: [ ': ' , aCommand executable , ' is not installed on this host' ]
				ifFalse: [ '' ]) , aPointer
]

{ #category : 'accessing' }
GtLOperationStep >> fileAt: aLocation [
	"The file of aLocation as my operation's environment resolves it (GtLOperationEnvironment>>#fileAt:); a read-back step has only its host's roots."

	^ operation environment
		ifNil: [ host fileAt: aLocation ]
		ifNotNil: [ :anEnvironment | anEnvironment fileAt: aLocation ]
]

{ #category : 'progress' }
GtLOperationStep >> fraction [
	(total isNil or: [ total = 0 or: [ done isNil ] ]) ifTrue: [ ^ nil ].
	^ (done / total) asFloat min: 1.0
]

{ #category : 'views' }
GtLOperationStep >> gtTraceFor: aView [
	<gtView>
	^ (self record gtEntriesFor: aView)
		question: 'What did this step do, in order and when: notes, decisions, commands, files, waits, remote calls?'
]

{ #category : 'accessing' }
GtLOperationStep >> host [
	^ host
]

{ #category : 'accessing' }
GtLOperationStep >> index [
	^ planStep index
]

{ #category : 'building' }
GtLOperationStep >> intent [
	^ planStep intent
]

{ #category : 'building' }
GtLOperationStep >> intent: aString [
	planStep intent: aString
]

{ #category : 'testing' }
GtLOperationStep >> isCancelRequested [
	^ operation isCancelRequested
]

{ #category : 'testing' }
GtLOperationStep >> isCommitPoint [
	^ planStep isCommitPoint
]

{ #category : 'testing' }
GtLOperationStep >> isDone [
	^ self state = #done
]

{ #category : 'testing' }
GtLOperationStep >> isGuard [
	^ planStep role = #guard
]

{ #category : 'testing' }
GtLOperationStep >> isPending [
	^ self state = #pending
]

{ #category : 'testing' }
GtLOperationStep >> isRunning [
	^ self state = #running
]

{ #category : 'accessing' }
GtLOperationStep >> label [
	^ planStep label
]

{ #category : 'accessing' }
GtLOperationStep >> label: aString [
	planStep label: aString
]

{ #category : 'processes' }
GtLOperationStep >> leftovers [
	^ leftovers ifNil: [ leftovers := IdentityDictionary new ]
]

{ #category : 'processes' }
GtLOperationStep >> leftoversOf: aProcess [
	"The files the undo that stops aProcess deletes (own:leaving:)."

	^ self leftovers at: aProcess ifAbsent: [ #() ]
]

{ #category : 'testing' }
GtLOperationStep >> losesWork [
	^ planStep losesWork notNil
]

{ #category : 'tracing' }
GtLOperationStep >> message [
	^ message
]

{ #category : 'tracing' }
GtLOperationStep >> message: aString [
	message := aString.
	record note: aString.
	operation announceProgress
]

{ #category : 'tracing' }
GtLOperationStep >> note: aString [
	record note: aString
]

{ #category : 'accessing' }
GtLOperationStep >> operation [
	^ operation
]

{ #category : 'outputs' }
GtLOperationStep >> output: aKey put: aValue [
	(GtLJson isJson: aValue)
		ifFalse: [ ^ self error: 'the output ' , aKey , ' is not JSON: ' , aValue printString ].
	outputs at: aKey asString put: aValue.
	operation noteOutput: aKey value: aValue step: self index secret: false.
	^ aValue
]

{ #category : 'outputs' }
GtLOperationStep >> outputOf: aReference [
	^ operation outputOf: aReference
]

{ #category : 'outputs' }
GtLOperationStep >> outputs [
	^ outputs
]

{ #category : 'processes' }
GtLOperationStep >> own: aProcess [
	"Owned until the commit point: a cancel TERMs it at once, and its undo stops it; shown as mine until it ends or I release it."

	self ownedProcesses add: aProcess.
	operation own: aProcess from: self.
	^ aProcess
]

{ #category : 'processes' }
GtLOperationStep >> own: aProcess leaving: theLocations [
	"Owned as own: does; the undo that stops it also deletes theLocations once its tree ended: the files a command leaves when it is stopped or cut (its exit file, a part file)."

	self leftovers at: aProcess put: theLocations asArray.
	^ self own: aProcess
]

{ #category : 'processes' }
GtLOperationStep >> ownedProcesses [
	"The processes I started and still show; my operation owns them."

	^ ownedProcesses ifNil: [ ownedProcesses := OrderedCollection new ]
]

{ #category : 'accessing' }
GtLOperationStep >> planStep [
	^ planStep
]

{ #category : 'printing' }
GtLOperationStep >> printOn: aStream [
	aStream
		nextPutAll: self label;
		nextPutAll: ' (';
		nextPutAll: self state;
		nextPutAll: ')'
]

{ #category : 'progress' }
GtLOperationStep >> progress: aDone of: aTotal unit: aUnit [
	"Announced as a message is, at most every 500 ms for the whole operation (GtLOperation>>#announceProgress)."

	done := aDone.
	total := aTotal.
	unit := aUnit.
	operation announceProgress

]

{ #category : 'progress' }
GtLOperationStep >> progressText [
	total
		ifNil: [ done ifNil: [ ^ '' ].
			unit = #bytes ifTrue: [ ^ (done / 1048576) rounded printString , ' MB' ].
			^ done printString , ' ' , (unit ifNil: [ '' ]) ].
	unit = #bytes
		ifTrue: [ ^ (done / 1048576) rounded printString , ' / '
				, (total / 1048576) rounded printString , ' MB' ].
	^ done printString , ' / ' , total printString , ' ' , (unit ifNil: [ '' ])
]

{ #category : 'accessing' }
GtLOperationStep >> readOnly [
	^ self copy setHost: host asReadOnly
]

{ #category : 'tracing' }
GtLOperationStep >> record [
	^ record
]

{ #category : 'processes' }
GtLOperationStep >> release: aProcess [
	"A process of mine that ended by itself, or that I hand over: my operation no longer owns it, and its undo is skipped (GtLOperation>>#release:)."

	self ownedProcesses remove: aProcess ifAbsent: [ nil ].
	operation release: aProcess
]

{ #category : 'running' }
GtLOperationStep >> run [
	"My action on its own, outside a run of my operation, as an example traces one step: recorded, not journaled."

	record start.
	[ record during: [ planStep action performIn: self ] ] ensure: [ record end ]
]

{ #category : 'processes' }
GtLOperationStep >> run: aCommand [
	"A short command (GtLCommand) through my host, traced with its exit code and output tail; answers its GtLProcessResult."

	| anEntry aResult |
	anEntry := record add: (GtLTraceCommand of: aCommand mode: #ran).
	aResult := host run: aCommand.
	anEntry endedWith: aResult.
	^ aResult
]

{ #category : 'children' }
GtLOperationStep >> runChild: aKindKey on: aTargetId request: aRequest within: aDuration [
	"Plans the child from fresh facts now, submits it with my operation as its parent and cause, and waits for its end, at most aDuration: then it is cancelled and my step fails. A cancel of my operation cancels it, and my step ends cancelled even when the child ended before the wait looked again; a refused child answers at once."

	| aTarget aPlanner aChild |
	aTarget := self environment targetAt: aTargetId.
	aTarget ifNil: [ self failWith: 'no target ' , aTargetId printString , ' in this image' ].
	aPlanner := self environment plannerAt: aKindKey.
	aPlanner ifNil: [ self failWith: 'no planner reads the kind ' , aKindKey printString , ' in this image' ].
	aChild := self environment runner
			submit: (aPlanner planFor: aRequest on: aTarget)
			confirmed: nil
			requester: 'operation ' , operation id
			cause: operation id
			parent: operation id.
	self message: 'runs ' , aChild id.
	(self
		waitFor: aChild label , ' (' , aChild id , ')'
		until: [ aChild isEnded ]
		timeout: aDuration)
		ifFalse: [ aChild cancel.
			self
				failWith: aChild label , ' (' , aChild id , ') did not end within ' , (GtLWaitFailed textOf: aDuration)
						, ': it is cancelled' ].
	self checkCancel.
	^ aChild
]

{ #category : 'processes' }
GtLOperationStep >> runLong: aCommand exitCodeFile: anExitLocation processFile: aProcessLocationOrNil leaving: theLocations timeout: aDuration progress: aBlock [
	"runLong:exitCodeFile:timeout:progress:, whose undo also deletes theLocations, the exit file, when it is a location, and the process file once the command's tree ended (own:leaving:): what a cut or a stop of the command leaves. A command whose files another image may find once mine died (a download beside a shared file) has a process file: the command's identity (pid and start time) is written into it as soon as the command started, so the next owner of those files stops that process and nothing else (GtLDownloadAction>>#stopCommandsRecordedIn:of:in:); it goes once the command ended, else when my operation ends. A liveness read that fails is no answer: it is read again at the next look."

	| anEntry aProcess aProcessFile anExitCode aNextLook aStop |
	anEntry := record add: (GtLTraceCommand of: aCommand mode: #started).
	aProcessFile := aProcessLocationOrNil
			ifNotNil: [ self fileAt: aProcessLocationOrNil ].
	aProcess := self
			own: (host startLong: aCommand exitCodeFile: (self fileAt: anExitLocation))
			leaving: ((anExitLocation respondsTo: #root)
					ifTrue: [ theLocations asArray copyWith: anExitLocation ]
					ifFalse: [ theLocations asArray ])
					, (aProcessLocationOrNil ifNil: [ #() ] ifNotNil: [ {aProcessLocationOrNil} ]).
	anEntry process: aProcess asProcessIdentity.
	aProcessFile
		ifNotNil: [ self
				addEndAction: [ :anOperation | (host exists: aProcessFile) ifTrue: [ host deleteTree: aProcessFile ] ].
			host
				writeJson: (GtLProcessIdentity pid: aProcess pid startTime: aProcess startTime)
						asDictionary
				to: aProcessFile ].
	aNextLook := 0.
	(self
		waitFor: aCommand executable , ' to end'
		until: [ aBlock value.
			(anExitCode := self exitCodeAt: anExitLocation) notNil
				or: [ Time millisecondClockValue >= aNextLook
						and: [ aNextLook := Time millisecondClockValue + 1000.
							([ aProcess isAlive ] on: Error do: [ :anError | anError return: true ])
								not and: [ (anExitCode := self exitCodeAt: anExitLocation) isNil ] ] ] ]
		timeout: aDuration)
		ifFalse: [ ^ self
				error: aCommand executable , ' did not end within ' , aDuration printString ].
	anExitCode ifNil: [ aStop := self stopTheGroupLeftBy: aProcess ].
	self release: aProcess.
	aProcessFile ifNotNil: [ host deleteTree: aProcessFile ].
	self checkCancel.
	anExitCode
		ifNil: [ ^ self
				failWith: aCommand executable
						, ' ended without writing its exit code: the disk may be full, or the command was killed'
						, (aStop ifNil: [ '' ] ifNotNil: [ '; ' , aStop ]) ].
	anEntry exitCode: anExitCode.
	^ anExitCode
]

{ #category : 'processes' }
GtLOperationStep >> runLong: aCommand exitCodeFile: anExitLocation timeout: aDuration progress: aBlock [
	"A long command (GtLCommand), owned while it runs, that writes its exit code into anExitLocation when it ends; answers the exit code. aBlock is evaluated at each poll. About once a second the wait asks my host whether the process still lives: one that is gone without an exit code (a full disk refused the file, or it was killed) fails me at once."

	^ self
		runLong: aCommand
		exitCodeFile: anExitLocation
		processFile: nil
		leaving: #()
		timeout: aDuration
		progress: aBlock
]

{ #category : 'processes' }
GtLOperationStep >> runLongOrFail: aCommand exitCodeFile: anExitLocation processFile: aProcessLocationOrNil leaving: theLocations timeout: aDuration progress: aBlock failure: aStringOrBlock [
	"A long command that must succeed (runLong:exitCodeFile:processFile:leaving:timeout:progress:, aBlock at each poll): its exit file is deleted before it starts and once it ended, also when a cancel or an error ends the wait (and again when my operation ends, after a stopped command wrote it), and an exit code other than 0 fails me with the text of aStringOrBlock (a block is evaluated once the command ended) and the code; 127 is the shell's program not found. The code comes before a pointer to a log that ends the text (' (see …)')."

	| anExitFile anExitCode |
	anExitFile := self fileAt: anExitLocation.
	host deleteTree: anExitFile.
	[ anExitCode := self
			runLong: aCommand
			exitCodeFile: anExitLocation
			processFile: aProcessLocationOrNil
			leaving: theLocations
			timeout: aDuration
			progress: aBlock ]
		ensure: [ host deleteTree: anExitFile.
			anExitCode
				ifNil: [ self addEndAction: [ :anOperation | host deleteTree: anExitFile ] ] ].
	anExitCode = 0 ifTrue: [ ^ self ].
	^ self
		failWith: (self
				failureText: aStringOrBlock value
				exitCode: anExitCode
				of: aCommand)
]

{ #category : 'processes' }
GtLOperationStep >> runLongOrFail: aCommand exitCodeFile: anExitLocation timeout: aDuration failure: aString [
	"A long command that must succeed, without progress (runLongOrFail:exitCodeFile:timeout:progress:failure:)."

	^ self
		runLongOrFail: aCommand
		exitCodeFile: anExitLocation
		timeout: aDuration
		progress: [  ]
		failure: aString
]

{ #category : 'processes' }
GtLOperationStep >> runLongOrFail: aCommand exitCodeFile: anExitLocation timeout: aDuration progress: aBlock failure: aStringOrBlock [
	"A long command that must succeed (runLongOrFail:exitCodeFile:processFile:leaving:timeout:progress:failure:)."

	^ self
		runLongOrFail: aCommand
		exitCodeFile: anExitLocation
		processFile: nil
		leaving: #()
		timeout: aDuration
		progress: aBlock
		failure: aStringOrBlock
]

{ #category : 'outputs' }
GtLOperationStep >> secretOutput: aKey put: aValue [
	secretOutputNames add: aKey asString.
	operation noteOutput: aKey value: aValue step: self index secret: true.
	^ aValue
]

{ #category : 'outputs' }
GtLOperationStep >> secretOutputNames [
	^ secretOutputNames
]

{ #category : 'private' }
GtLOperationStep >> setHost: aHost [
	host := aHost
]

{ #category : 'initialization' }
GtLOperationStep >> setOperation: anOperation planStep: aPlanStep [
	"An operation read back from a journal has no environment: its steps have no host and only show what was journaled."

	operation := anOperation.
	planStep := aPlanStep.
	host := anOperation environment
			ifNotNil: [ :anEnvironment | anEnvironment host ].
	record := GtLStepRecord new clock: anOperation environment.
	outputs := OrderedDictionary new.
	secretOutputNames := OrderedCollection new.
	checkFindings := Dictionary new
]

{ #category : 'processes' }
GtLOperationStep >> spawn: aCommand [
	"A detached process (GtLCommand) through my host, traced with its process; not owned until own:."

	| anEntry aProcess |
	anEntry := record add: (GtLTraceCommand of: aCommand mode: #spawned).
	aProcess := host spawn: aCommand.
	anEntry process: aProcess asProcessIdentity.
	^ aProcess
]

{ #category : 'accessing' }
GtLOperationStep >> state [
	"pending, checking, running, done, skipped, failed, cancelled, interrupted or notRun, from my operation's events (GtLStepRun)."

	^ operation stateOfStep: planStep
]

{ #category : 'processes' }
GtLOperationStep >> stopTheGroupLeftBy: aProcess [
	"A long command whose own process is gone without its exit code may leave members of its process group writing (its cp or curl, once its wrapper alone was killed): they are stopped before I fail, TERM, then KILL after the timeout (GtLStopProcessTreeAction>>#stopTreeIn:), so the undo that runs once I failed never races them. Only I take the group, by the process I started, which was alive at my last look (GtLHost>>#processGroupLeftBy:): the members of its group keep that id from being given to another process. They are noted as the command's tree, so its undo finds them too. Answers what was done, or nil when none was left; a group that cannot be listed is not stopped."

	| theMembers aStop |
	theMembers := [ host processGroupLeftBy: aProcess ]
			on: Error
			do: [ :anError | anError return: #() ].
	theMembers ifEmpty: [ ^ nil ].
	aStop := GtLStopProcessTreeAction process: aProcess.
	self environment noteProcessTree: theMembers of: aStop.
	^ theMembers size printString , ' of its process group still ran: '
		, (aStop stopTreeIn: self)
]

{ #category : 'accessing' }
GtLOperationStep >> target [
	^ operation target
]

{ #category : 'waiting' }
GtLOperationStep >> waitFor: aSubject until: aBlock timeout: aDuration [
	| aWait aStart anOutcome |
	aWait := record add: (GtLTraceWait subject: aSubject).
	aStart := record now.
	anOutcome := #cancelled.
	^ [ | aMet |
	aMet := self environment waiter
			waitUntil: [ aWait addPoll.
				aBlock value ]
			timeout: aDuration
			cancelIf: [ operation isCancelRequested and: [ operation isCompensating not ] ].
	anOutcome := aMet ifTrue: [ #met ] ifFalse: [ #timedOut ].
	aMet ] ensure: [ aWait ended: anOutcome after: record now - aStart ]
]

{ #category : 'waiting' }
GtLOperationStep >> waitUntil: aBlock timeout: aDuration [
	^ self
		waitFor: (message ifNil: [ 'the condition of ' , self label ])
		until: aBlock
		timeout: aDuration
]
