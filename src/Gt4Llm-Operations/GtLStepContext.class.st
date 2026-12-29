"
I am a step of a plan while its operation runs it: what an action's check, undo and change work with.

An action ({{gtClass:GtLAction}}) gets me in checkIn:, undoActionIn: and performIn:. My protocol:
- the host and its files: {{gtMethod:GtLStepContext>>#host}}, {{gtMethod:GtLStepContext>>#fileAt:}};
- commands ({{gtClass:GtLCommand}}) through the host, traced in my step trace ({{gtClass:GtLStepTrace}}): {{gtMethod:GtLStepContext>>#run:}}, {{gtMethod:GtLStepContext>>#spawn:}}, {{gtMethod:GtLStepContext>>#runLong:exitCodeFile:processFile:leaving:timeout:progress:}};
- processes: {{gtMethod:GtLStepContext>>#own:}} and {{gtMethod:GtLStepContext>>#own:leaving:}} make a process my operation's until the commit point, by the rules of {{gtClass:GtLOwnedProcesses}}, and {{gtMethod:GtLStepContext>>#disown:}} hands it over;
- waits and cancel: {{gtMethod:GtLStepContext>>#waitUntil:timeout:}}, {{gtMethod:GtLStepContext>>#waitFor:until:timeout:}} (also for the ends of other operations, such as children), {{gtMethod:GtLStepContext>>#checkCancel}}; the waits of an undo are not cancelled ({{gtMethod:GtLStepContext>>#isCancelPending}});
- what the step says: message:, note:, decided:, {{gtMethod:GtLStepContext>>#failWith:}}, and {{gtMethod:GtLStepContext>>#progress:of:unit:}}, kept as one value ({{gtClass:GtLStepProgress}}) and announced at most every 500 ms;
- outputs: {{gtMethod:GtLStepContext>>#output:put:}} (journaled), {{gtMethod:GtLStepContext>>#outputOf:}} (an earlier step's output);
- {{gtMethod:GtLStepContext>>#addUndo:}}, which refines the undo while I run and is journaled at once, in my operation's pending undo ({{gtClass:GtLPendingUndo}}).

My read-only copy has the read-only host: checks and undos are decided on it. My state comes from my operation's events, and a {{gtClass:GtLStepRun}} tells it, live or read back.
"
Class {
	#name : 'GtLStepContext',
	#superclass : 'Object',
	#instVars : [
		'operation',
		'planStep',
		'host',
		'stepTrace',
		'message',
		'outputs',
		'checkFindings',
		'progress'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLStepContext class >> operation: anOperation planStep: aPlanStep [
	^ self new setOperation: anOperation planStep: aPlanStep
]

{ #category : 'ending' }
GtLStepContext >> addEndAction: aBlock [
	^ operation addEndAction: aBlock
]

{ #category : 'undo' }
GtLStepContext >> addUndo: anAction [
	^ operation pendingUndo
		record: anAction
		step: self index
		addedWhileRunning: true
]

{ #category : 'cancelling' }
GtLStepContext >> checkCancel [
	self isCancelPending ifTrue: [ GtLOperationCancelled signal: 'cancelled' ]
]

{ #category : 'accessing' }
GtLStepContext >> checkMemo [
	"What the check of my action found that its perform takes over (such as a render it made), or nil. It is kept in checkFindings, which my read-only copy shares with me, so the check's copy hands it over."

	^ checkFindings at: #memo ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLStepContext >> checkMemo: anObject [
	checkFindings at: #memo put: anObject
]

{ #category : 'tracing' }
GtLStepContext >> decided: aString [
	message := aString.
	stepTrace decided: aString.
	operation announceProgress
]

{ #category : 'processes' }
GtLStepContext >> disown: aProcess [
	"A process that ended by itself, or that I hand over: my operation no longer owns it, and its undo is skipped (GtLOperation>>#disown:)."

	operation disown: aProcess
]

{ #category : 'private' }
GtLStepContext >> endMessage: aString [
	"The message my end line keeps, a failure's included, so what I say is what was journaled; no trace entry."

	message := aString
]

{ #category : 'accessing' }
GtLStepContext >> environment [
	^ operation environment
]

{ #category : 'processes' }
GtLStepContext >> exitCodeAt: anExitLocation [
	"The exit code a long command wrote, or nil while the file is missing or not written yet."

	^ [ (host readJson: (self fileAt: anExitLocation))
		ifNotNil: [ :aValue | aValue isInteger ifTrue: [ aValue ] ifFalse: [ nil ] ] ]
		on: Error
		do: [ :anError | anError return: nil ]
]

{ #category : 'tracing' }
GtLStepContext >> failWith: aString [
	^ self error: aString
]

{ #category : 'processes' }
GtLStepContext >> failureText: aString exitCode: anExitCode of: aCommand [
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
GtLStepContext >> fileAt: aLocation [
	"The file of aLocation as my operation's environment resolves it (GtLOperationEnvironment>>#fileAt:). A step read back from a journal has no environment and resolves no location."

	^ operation environment
		ifNil: [ self
				error: 'a step read back from a journal resolves no location: ' , aLocation printString ]
		ifNotNil: [ :anEnvironment | anEnvironment fileAt: aLocation ]
]

{ #category : 'views' }
GtLStepContext >> gtTraceFor: aView [
	<gtView>
	^ (self stepTrace gtEntriesFor: aView)
		question: 'What did this step do, in order and when: notes, decisions, commands, files, waits, remote calls?'
]

{ #category : 'accessing' }
GtLStepContext >> host [
	^ host
]

{ #category : 'accessing' }
GtLStepContext >> index [
	^ planStep index
]

{ #category : 'building' }
GtLStepContext >> intent [
	^ planStep intent
]

{ #category : 'building' }
GtLStepContext >> intent: aString [
	planStep intent: aString
]

{ #category : 'cancelling' }
GtLStepContext >> isCancelPending [
	"A cancel of my operation was asked and its undo has not begun."

	^ operation isCancelRequested and: [ operation pendingUndo isRunning not ]
]

{ #category : 'testing' }
GtLStepContext >> isCancelRequested [
	^ operation isCancelRequested
]

{ #category : 'testing' }
GtLStepContext >> isCommitPoint [
	^ planStep isCommitPoint
]

{ #category : 'testing' }
GtLStepContext >> isDone [
	^ self state = #done
]

{ #category : 'testing' }
GtLStepContext >> isGuard [
	^ planStep role = #guard
]

{ #category : 'testing' }
GtLStepContext >> isPending [
	^ self state = #pending
]

{ #category : 'testing' }
GtLStepContext >> isRunning [
	^ self state = #running
]

{ #category : 'accessing' }
GtLStepContext >> label [
	^ planStep label
]

{ #category : 'accessing' }
GtLStepContext >> label: aString [
	planStep label: aString
]

{ #category : 'testing' }
GtLStepContext >> losesWork [
	^ planStep losesWork notNil
]

{ #category : 'tracing' }
GtLStepContext >> message [
	^ message
]

{ #category : 'tracing' }
GtLStepContext >> message: aString [
	message := aString.
	stepTrace note: aString.
	operation announceProgress
]

{ #category : 'tracing' }
GtLStepContext >> note: aString [
	stepTrace note: aString
]

{ #category : 'accessing' }
GtLStepContext >> operation [
	^ operation
]

{ #category : 'outputs' }
GtLStepContext >> output: aKey put: aValue [
	(GtLCanonicalJson isJson: aValue)
		ifFalse: [ ^ self error: 'the output ' , aKey , ' is not JSON: ' , aValue printString ].
	outputs at: aKey asString put: aValue.
	^ aValue
]

{ #category : 'outputs' }
GtLStepContext >> outputOf: aReference [
	^ operation outputOf: aReference
]

{ #category : 'outputs' }
GtLStepContext >> outputs [
	^ outputs
]

{ #category : 'processes' }
GtLStepContext >> own: aProcess [
	"Owned by my operation until the commit point: a cancel TERMs it at once, and its undo stops it (GtLOwnedProcesses)."

	^ self own: aProcess leaving: #()
]

{ #category : 'processes' }
GtLStepContext >> own: aProcess leaving: theLocations [
	"Owned as own: does; the undo that stops it also deletes theLocations once its tree ended: the files a command leaves when it is stopped or cut (its exit file, a part file)."

	operation
		own: aProcess
		from: self
		leaving: theLocations.
	^ aProcess
]

{ #category : 'accessing' }
GtLStepContext >> planStep [
	^ planStep
]

{ #category : 'printing' }
GtLStepContext >> printOn: aStream [
	aStream
		nextPutAll: self label;
		nextPutAll: ' (';
		nextPutAll: self state;
		nextPutAll: ')'
]

{ #category : 'progress' }
GtLStepContext >> progress [
	"How far I got, as my action last said (progress:of:unit:): a GtLStepProgress."

	^ progress
]

{ #category : 'progress' }
GtLStepContext >> progress: aDone of: aTotal unit: aUnit [
	"Announced as a message is, at most every 500 ms for the whole operation (GtLOperation>>#announceProgress)."

	progress := GtLStepProgress
			done: aDone
			of: aTotal
			unit: aUnit.
	operation announceProgress
]

{ #category : 'accessing' }
GtLStepContext >> readOnly [
	^ self copy setHost: host asReadOnly
]

{ #category : 'running' }
GtLStepContext >> run [
	"My action on its own, outside a run of my operation, as an example traces one step: recorded, not journaled."

	stepTrace start.
	[ stepTrace during: [ planStep action performIn: self ] ] ensure: [ stepTrace end ]
]

{ #category : 'processes' }
GtLStepContext >> run: aCommand [
	"A short command (GtLCommand) through my host, traced with its exit code and output tail; answers its GtLCommandResult."

	| anEntry aResult |
	anEntry := stepTrace add: (GtLTraceCommand of: aCommand mode: #ran).
	aResult := host run: aCommand.
	anEntry endedWith: aResult.
	^ aResult
]

{ #category : 'processes' }
GtLStepContext >> runLong: aCommand exitCodeFile: anExitLocation processFile: aProcessLocationOrNil leaving: theLocations timeout: aDuration progress: aBlock [
	"runLong:exitCodeFile:timeout:progress:, whose undo also deletes theLocations, the exit file, when it is a location, and the process file once the command's tree ended (own:leaving:): what a cut or a stop of the command leaves. A command whose files another image may find once mine died (a download beside a shared file) has a process file: the command's identity (pid and start time) is written into it as soon as the command started, so the next owner of those files stops that process and nothing else (GtLDownloadAction>>#stopCommandsRecordedIn:of:in:); it goes once the command ended, else when my operation ends. A liveness read that fails is no answer: it is read again at the next look."

	| anEntry aProcess aProcessFile anExitCode aNextLook aStop |
	anEntry := stepTrace add: (GtLTraceCommand of: aCommand mode: #started).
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
	self disown: aProcess.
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
GtLStepContext >> runLongOrFail: aCommand exitCodeFile: anExitLocation processFile: aProcessLocationOrNil leaving: theLocations timeout: aDuration progress: aBlock failure: aStringOrBlock [
	"A long command that must succeed: its exit file is deleted before it starts and once it ended, and an exit code other than 0 fails me with aStringOrBlock's text and the code (127: the shell found no program)."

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
GtLStepContext >> runLongOrFail: aCommand exitCodeFile: anExitLocation timeout: aDuration failure: aString [
	"A long command that must succeed, without progress (runLongOrFail:exitCodeFile:timeout:progress:failure:)."

	^ self
		runLongOrFail: aCommand
		exitCodeFile: anExitLocation
		timeout: aDuration
		progress: [  ]
		failure: aString
]

{ #category : 'processes' }
GtLStepContext >> runLongOrFail: aCommand exitCodeFile: anExitLocation timeout: aDuration progress: aBlock failure: aStringOrBlock [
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

{ #category : 'private' }
GtLStepContext >> setHost: aHost [
	host := aHost
]

{ #category : 'initialization' }
GtLStepContext >> setOperation: anOperation planStep: aPlanStep [
	"An operation read back from a journal has no environment: its steps have no host and only show what was journaled."

	operation := anOperation.
	planStep := aPlanStep.
	host := anOperation environment
			ifNotNil: [ :anEnvironment | anEnvironment host ].
	stepTrace := GtLStepTrace new clock: anOperation environment.
	outputs := OrderedDictionary new.
	checkFindings := Dictionary new.
	progress := GtLStepProgress none
]

{ #category : 'processes' }
GtLStepContext >> spawn: aCommand [
	"A detached process (GtLCommand) through my host, traced with its process; not owned until own:."

	| anEntry aProcess |
	anEntry := stepTrace add: (GtLTraceCommand of: aCommand mode: #spawned).
	aProcess := host spawn: aCommand.
	anEntry process: aProcess asProcessIdentity.
	^ aProcess
]

{ #category : 'accessing' }
GtLStepContext >> state [
	"pending, checking, running, done, skipped, failed, cancelled, interrupted or notRun, from my operation's events (GtLStepRun)."

	^ operation stateOfStep: planStep
]

{ #category : 'tracing' }
GtLStepContext >> stepTrace [
	^ stepTrace
]

{ #category : 'processes' }
GtLStepContext >> stopTheGroupLeftBy: aProcess [
	"A long command whose own process is gone without its exit code may leave members of its process group writing: they are stopped (GtLStopProcessTreeAction>>#stopTreeIn:) and noted as its tree before I fail, so the undo never races them. Answers what was done, or nil when none was left or the group cannot be listed."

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
GtLStepContext >> target [
	^ operation target
]

{ #category : 'waiting' }
GtLStepContext >> waitFor: aSubject until: aBlock timeout: aDuration [
	"Whether aBlock became true within aDuration, polled by the environment's poller; a cancel of my operation stops the wait. My trace keeps the wait."

	| aWait aStart anOutcome |
	aWait := stepTrace add: (GtLTraceWait subject: aSubject).
	aStart := stepTrace now.
	anOutcome := #cancelled.
	^ [ | aMet |
	aMet := self environment poller
			waitUntil: [ aWait addPoll.
				aBlock value ]
			timeout: aDuration
			cancelIf: [ self isCancelPending ].
	anOutcome := aMet ifTrue: [ #met ] ifFalse: [ #timedOut ].
	aMet ] ensure: [ aWait ended: anOutcome after: stepTrace now - aStart ]
]

{ #category : 'waiting' }
GtLStepContext >> waitUntil: aBlock timeout: aDuration [
	^ self
		waitFor: (message ifNil: [ 'the condition of ' , self label ])
		until: aBlock
		timeout: aDuration
]
