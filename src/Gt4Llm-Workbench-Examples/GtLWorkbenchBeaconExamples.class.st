"
I test the workbench's Beacon log, the file of signals the lease holder writes under its root, and that no Beacon file is ever deleted.

The examples run on fake workbenches and read the files back with {{gtClass:GtLBeaconLogReader}}. They cover:
- a workbench that holds its lease writes `logs/beacon-workbench-<VM session>-<instance>.jsonl` under its root, with the lease, the operations and their steps, the ports, the host calls, the MCP tool calls and the monitor cycles ({{gtMethod:GtLWorkbenchBeaconExamples>>#aWorkbenchThatHoldsItsLeaseWritesItsBeaconLogUnderItsRoot}})
- a workbench without its lease writes none, its release is its last signal, and a lease lost at admission stops the file at once
- an agent launch is a launch signal, and the MCP tool calls and monitor cycles group by their own keys ({{gtMethod:GtLWorkbenchBeaconExamples>>#mcpToolCallsAndMonitorCyclesAreSignalsToo}})
- a logger that fails on every signal changes no call of the workbench
- the setting writesBeaconLogs turns the file off and on again, applied once its change operation ended ({{gtMethod:GtLWorkbenchBeaconExamples>>#theBeaconLogSettingTurnsTheFileOffAndOnAgain}})
- the Log view reads a file only when its row is expanded
- a Delete keeps the Beacon files of the work session and of its agent image under the root's `logs/sessions/<name>/`, and so does the trash sweep ({{gtMethod:GtLWorkbenchBeaconExamples>>#aDeleteKeepsTheBeaconFilesOfTheWorkSession}})
- the workbench deletes no Beacon file ({{gtMethod:GtLWorkbenchBeaconExamples>>#theWorkbenchDeletesNoBeaconFile}})
- each run has its own file: two workbench objects of one VM session write their own files, a startup stops the Beacon log of the previous run, and a refused startup stops its own
- an agent image without GT's Beacon skips Gt4Llm-Operations-Beacon at start ({{gtMethod:GtLWorkbenchBeaconExamples>>#anImageWithoutBeaconSkipsOperationsBeaconAtStart}})

{{gtExample:GtLWorkbenchBeaconExamples>>#mcpToolCallsAndMonitorCyclesAreSignalsToo|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchBeaconExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Beacon',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Beacon'
}

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> aDeleteKeepsTheBeaconFileTheAgentImageWrote [
	"The agent image writes its own Beacon file, logs/beacon-agent-<VM session>.jsonl, at its start (here the fake processes service's images run the real startup with Beacon). A Delete keeps that file with the work session's other Beacon files under the root's logs/sessions/<name>/, also after the trash sweep."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 deleting a work session keeps the Beacon file its agent image wrote'>
	| aWorkSession aWorkbench aProcessService aStart aFile aDelete aKept |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aProcessService := aWorkSession system host processes.
	aProcessService agentImagesWriteBeaconLogs.
	[ aStart := aWorkSession startImage.
	self assert: aStart isDone description: [ aStart summary ].
	aFile := aWorkSession directory / 'logs'
			/ ('beacon-agent-' , aWorkSession imageController identity vmSessionId , '.jsonl').
	self assert: aFile exists.
	self assert: (aFile contents includesSubstring: 'startup').
	self assert: aWorkSession stopImage isDone ]
		ensure: [ aProcessService agentImageStartups do: [ :each | each stopBeaconLog ] ].
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	aWorkbench sweepTrash.
	aKept := aWorkbench layout logsDirectory / 'sessions'
			/ aWorkSession name asString / aFile basename.
	self assert: aKept exists.
	self assert: (aKept contents includesSubstring: 'startup').
	self assert: aWorkSession directory exists not.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> aDeleteKeepsTheBeaconFilesOfTheWorkSession [
	"No Beacon file is ever deleted: a Delete keeps the Beacon files of the work session's logs in a typed step of its own before it moves the folder to trash; they are under the root's logs/sessions/<name>/ with their contents, also after the trash sweep."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 deleting a work session keeps its Beacon files under the root''s logs'>
	| aWorkSession aWorkbench aFile aDelete aKept |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aFile := aWorkSession directory / 'logs' / 'beacon-agent-vm-1.jsonl'.
	aFile parent ensureCreateDirectory.
	aFile
		writeStreamDo: [ :s | 
			s
				nextPutAll: '{"a":1}';
				lf ].
	aDelete := aWorkSession delete.
	self assert: aDelete isDone description: [ aDelete summary ].
	self
		assert: (aDelete steps detect: [ :each | each label = 'Keep the Beacon files' ]) message
		equals: 'kept 1 Beacon file under logs/sessions/' , aWorkSession name asString.
	aWorkbench sweepTrash.
	aKept := aWorkbench layout logsDirectory / 'sessions'
			/ aWorkSession name asString / 'beacon-agent-vm-1.jsonl'.
	self assert: aKept exists.
	self assert: aKept contents equals: '{"a":1}' , String lf.
	self assert: aWorkSession directory exists not.
	^ aDelete
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> aFailingLoggerChangesNoCallOfTheWorkbench [
	"A logger that fails on every signal: the lease, a stop with its host calls, a port reservation, an MCP tool call and a monitor cycle answer as without it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 a failing logger is a subscriber problem'>
	| aRun theWithout theWith aLogger |
	aRun := [ | aWorkSession aWorkbench aStop aCall |
		aWorkSession := GtLWorkbenchExamples new createdWorkSession.
		aWorkbench := aWorkSession workbench.
		aWorkbench lease acquire.
		aStop := aWorkSession stopAgent.
		aWorkbench portAllocator reserve: 8399 for: 'a client daemon'.
		aCall := self call: GtLListWorkSessionsTool new on: aWorkbench.
		self probeCycleOf: aWorkbench.
		{aWorkbench lease state.
			aStop summary.
			(aStop events collect: [ :each | each name ]) asArray.
			(aWorkbench portAllocator reservations associations
				collect: [ :each | each key -> each value asString ]) asSortedCollection
				asArray.
			aCall result printString size.
			aWorkbench monitor lastProbe notNil} ].
	theWithout := aRun value.
	aLogger := GtLFailingLogger new.
	aLogger startFor: GtLBeaconSignal.
	[ theWith := aRun value ] ensure: [ aLogger stop ].
	self assert: theWith equals: theWithout.
	^ theWith
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> aLaunchOfAnAgentIsALaunchSignal [
	"The workbench's emitter gives the launches of agents (newConversation, continueConversation, startAndContinue) launch signals; other operations keep operation signals."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 launches are Beacon signals of their own'>
	| aWorkSession aWorkbench aStop aContinue theSignals |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench lease acquire.
	aStop := aWorkSession stopAgent.
	aContinue := aWorkSession
			launch: (GtLAgentLaunch continueConversationWith: 'Go on').
	self assert: aContinue isDone description: [ aContinue summary ].
	self assert: aContinue plan kindKey asString equals: 'continueConversation'.
	theSignals := self signalsIn: aWorkbench beaconLog file.
	self
		assert: ((theSignals
				select: [ :each | 
					each correlationKey = aContinue id
						and: [ each isOneShot not and: [ (each isKindOf: GtLStepSignal) not ] ] ])
				collect: [ :each | each class ]) asArray
		equals: {GtLLaunchSignal.
				GtLLaunchSignal}.
	self
		assert: ((theSignals
				select: [ :each | 
					each correlationKey = aStop id
						and: [ each isOneShot not and: [ (each isKindOf: GtLStepSignal) not ] ] ])
				collect: [ :each | each class ]) asArray
		equals: {GtLOperationSignal.
				GtLOperationSignal}.
	^ theSignals
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> aLeaseLostAtAdmissionStopsTheBeaconFileAtOnce [
	"Another image writes itself into lease.lock while this one sleeps: the next submit is refused at admission, and from then on nothing is written under the root, the refusal included."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 the Beacon log file of the workbench image is written by the lease holder only'>
	| aWorkSession aWorkbench aFile aBefore anOther aStop |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	self assert: aWorkbench lease acquire.
	aFile := aWorkbench beaconLog file.
	aBefore := (self signalsIn: aFile) size.
	anOther := OrderedDictionary new
			at: 'holderId' put: 'another-image';
			at: 'vmSessionId' put: 'vm-another';
			at: 'imageDirectory' put: 'elsewhere';
			at: 'heartbeat' put: aWorkbench system now printString;
			yourself.
	aWorkbench lease file
		writeStreamDo: [ :aStream | 
			aStream truncate.
			aStream nextPutAll: (NeoJSONWriter toString: anOther) ].
	aStop := aWorkSession stopAgent.
	self assert: aStop isRefused description: [ aStop summary ].
	self assert: aWorkbench lease state equals: #heldByAnother.
	self assert: aWorkbench beaconLog emitter isWriting not.
	self call: GtLListWorkSessionsTool new on: aWorkbench.
	aWorkbench lease renew.
	self assert: (self signalsIn: aFile) size equals: aBefore.
	^ aStop
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> aRefusedStartupStopsItsBeaconLog [
	"A refused startup stops the Beacon log it started, so a later startup of the same VM session is the only one that writes the file."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 the agent image writes the Beacon file of its VM session only'>
	| aDirectory aRun |
	aDirectory := GtLAgentImagePackageExamples new descriptorDirectory.
	(aDirectory / 'logs' / 'agent-image-journal.jsonl') ensureCreateDirectory.
	aRun := self beaconAgentImageStartupOn: aDirectory.
	[ aRun runOnce.
	self assert: aRun operation isRefused.
	self assert: aRun beaconEmitter notNil.
	self assert: aRun beaconEmitter isWriting not ] ensure: [ aRun stopBeaconLog ].
	^ aRun
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> aStartupStopsTheBeaconLogOfThePreviousRun [
	"A startup of the next VM session (an image saved and started again) stops the Beacon log of the previous run, which the snapshot brought back, before it writes its own, so one file gets the events of one VM session."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 the agent image writes the Beacon file of its VM session only'>
	| aDirectory aScope aFirst aSecond |
	aDirectory := GtLAgentImagePackageExamples new descriptorDirectory.
	aScope := GtLStartupScope new.
	aFirst := (self beaconAgentImageStartupOn: aDirectory)
			scope: aScope;
			yourself.
	aSecond := (self beaconAgentImageStartupOn: aDirectory)
			scope: aScope;
			vmSessionId: 'vm-session-2';
			yourself.
	[ aFirst runOnce.
	self assert: aFirst beaconEmitter isWriting.
	aSecond runOnce.
	self assert: aFirst beaconEmitter isWriting not.
	self assert: aSecond beaconEmitter isWriting ]
		ensure: [ aFirst stopBeaconLog.
			aSecond stopBeaconLog ].
	^ aSecond
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> aWorkbenchThatHoldsItsLeaseWritesItsBeaconLogUnderItsRoot [
	"Taking the lease starts the workbench's Beacon log: logs/beacon-workbench-<VM session>-<instance>.jsonl under the root holds the lease taken, the operations with their steps, the ports, the host calls, the MCP tool calls and the monitor's probe cycles, and the Log view shows them grouped per operation and call."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 every operation event is also a Beacon signal, written to one log file per image start, on by default'>
	| aRequest aWorkbench aCreate theSignals theClasses aView theEntries |
	aRequest := GtLWorkbenchExamples new request.
	aWorkbench := aRequest workbench.
	self assert: aWorkbench settings writesBeaconLogs.
	self assert: aWorkbench lease acquire.
	aCreate := aWorkbench create: aRequest.
	self assert: aCreate isDone description: [ aCreate summary ].
	self call: GtLListWorkSessionsTool new on: aWorkbench.
	self probeCycleOf: aWorkbench.
	self
		assert: aWorkbench beaconLog file
		equals: aWorkbench layout root / 'logs'
				/ ('beacon-workbench-' , aWorkbench operationVmSession , '-'
						, aWorkbench operationEnvironment ids instance , '.jsonl').
	self
		assert: ((GtLWorkbenchSettings all detect: [ :each | each key = #writesBeaconLogs ])
				description
				includesSubstring: 'logs/beacon-workbench-<VM session>-<instance>.jsonl').
	self assert: aWorkbench beaconLog emitter isWriting.
	theSignals := self signalsIn: aWorkbench beaconLog file.
	theClasses := (theSignals collect: [ :each | each class ]) asSet.
	self
		assert: ({GtLLeaseSignal.
				GtLOperationSignal.
				GtLStepSignal.
				GtLPortSignal.
				GtLHostCallSignal.
				GtLMcpToolCallSignal.
				GtLMonitorCycleSignal} allSatisfy: [ :each | theClasses includes: each ]).
	self assert: theSignals first class equals: GtLLeaseSignal.
	self assert: theSignals first eventName equals: 'taken'.
	self
		assert: (theSignals select: [ :each | each correlationKey = aCreate id ]) size
		equals: aCreate events size.
	aView := aWorkbench beaconLog gtLogFor: GtPhlowEmptyView new.
	theEntries := (aView itemsProviderComputation value
			collect: [ :each | each logChildren first logChildren ]) first.
	self
		assert: (theEntries detect: [ :each | each logKeyText = aCreate id ]) subEvents size
		equals: (aCreate events count: [ :each | each name = #stepStarted ]).
	self assert: aWorkbench beaconLog emitter problems isEmpty.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> aWorkbenchWithoutItsLeaseWritesNoBeaconFile [
	"Only the lease holder writes under the root: a workbench that never took its lease has no Beacon log, and one that releases its lease writes the release as its last signal."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 the Beacon log file of the workbench image is written by the lease holder only'>
	| aWorkSession aWorkbench theSignals |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	self assert: aWorkbench beaconLog emitter isNil.
	self assert: aWorkbench layout logsDirectory exists not.
	aWorkbench lease acquire.
	aWorkbench lease release.
	self assert: aWorkbench beaconLog emitter isWriting not.
	self assert: aWorkSession stopAgent isDone.
	self call: GtLListWorkSessionsTool new on: aWorkbench.
	theSignals := self signalsIn: aWorkbench beaconLog file.
	self
		assert: (theSignals collect: [ :each | each eventName ]) asArray
		equals: #('taken' 'released').
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> anImageWithoutBeaconSkipsOperationsBeaconAtStart [
	"Operations-Beacon is an optional agent-image package: the export holds it, and the startup script loads it only when the image has every class of GT's Beacon its class definitions name (their superclasses and traits; the package's manifest needs only Pharo); an image without one of them loads the other packages."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 Beacon is optional in agent images: the application works without it'>
	| aWorkSession theNames anAssignment anOptional aScript theNeeded aPackage |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	theNames := aWorkSession spec bootstrapPackages asArray.
	self assert: (theNames includes: 'Gt4Llm-Operations-Beacon').
	self
		assert: (aWorkSession system host processes loadedPackageNames
				includes: 'Gt4Llm-Operations-Beacon').
	aPackage := self packageOrganizer packageNamed: 'Gt4Llm-Operations-Beacon'.
	theNeeded := Set new.
	(aPackage definedClasses reject: [ :aClass | aClass isManifest ])
		do: [ :aClass | 
			theNeeded add: aClass superclass.
			theNeeded addAll: aClass traitComposition allTraits ].
	theNeeded := (theNeeded
			reject: [ :each | 
				each == Object
					or: [ GtLWorkbenchPackages packageNames includes: each package name ] ])
			collect: [ :each | each name ].
	self
		assert: theNeeded
		equals: GtLWorkbenchPackages optionalAgentImagePackages first value asSet.
	aScript := (aWorkSession fileNamed: 'startup.st') contents.
	anAssignment := (RBParser parseExpression: aScript) allChildren
			detect: [ :each | 
				each isAssignment
					and: [ each variable name asString = 'thePackagesToLoad'
							and: [ each value isMessage
									and: [ each value receiver isBlock
											and: [ each value receiver arguments first name asString = 'theNames' ] ] ] ] ]
			ifNone: [ ^ self error: 'startup.st skips no optional package' ].
	anOptional := self class compiler
			evaluate: anAssignment value receiver sourceCode.
	self
		assert: (anOptional
				value: theNames
				value: [ :aClassName | Smalltalk globals includesKey: aClassName ])
		equals: theNames.
	theNeeded
		do: [ :aMissing | 
			self
				assert: (anOptional value: theNames value: [ :aClassName | aClassName ~= aMissing ])
				equals: (theNames copyWithout: 'Gt4Llm-Operations-Beacon') ].
	^ aScript
]

{ #category : 'fixtures' }
GtLWorkbenchBeaconExamples >> beaconAgentImageStartupOn: aDirectory [
	^ GtLAgentImagePackageExamples new
		agentImageStartupOn: aDirectory
		environment: (GtLFakeAgentImageEnvironment new
				beaconEmitterClass: GtLBeaconEmitter;
				yourself)
]

{ #category : 'fixtures' }
GtLWorkbenchBeaconExamples >> call: aTool on: aWorkbench [
	| aCall |
	aCall := GtLFunctionToolCall new.
	aCall rawArguments: Dictionary new.
	(aTool workbench: aWorkbench) performToolCall: aCall.
	^ aCall
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> mcpToolCallsAndMonitorCyclesAreSignalsToo [
	"Signals that are not operation events group by their own keys; the monitor's, the lease's and the ports' are normal operation, which Beacon's usual starting point leaves out."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 MCP tool calls, monitor cycles, the lease and the ports are Beacon signals too'>
	| theSignals aGrouper |
	theSignals := {(GtLMcpToolCallSignal
				key: 'mcp-1'
				event: 'toolCall'
				data: (Dictionary new at: 'tool' put: 'stopImage'; yourself))
				markAsStartSignal;
				yourself.
			GtLMonitorCycleSignal key: 'monitor' event: 'cycle' data: Dictionary new.
			(GtLMcpToolCallSignal key: 'mcp-1' event: 'toolCallEnded' data: Dictionary new)
				markAsEndSignal;
				yourself}.
	aGrouper := GtLEventsGrouper new.
	aGrouper processAll: theSignals.
	self assert: aGrouper rootEvents size equals: 1.
	self assert: aGrouper rootEntries size equals: 2.
	self
		assert: ((aGrouper eventOf: 'mcp-1') signals collect: [ :each | each eventName ]) asArray
		equals: #('toolCall' 'toolCallEnded').
	self
		assert: ({GtLMonitorCycleSignal. GtLLeaseSignal. GtLPortSignal} allSatisfy: [ :each | each gtNormalOperationSignal ]).
	self
		assert: ({GtLMcpToolCallSignal. GtLOperationSignal. GtLLaunchSignal. GtLHostCallSignal}
				noneSatisfy: [ :each | each gtNormalOperationSignal ]).
	^ aGrouper
]

{ #category : 'fixtures' }
GtLWorkbenchBeaconExamples >> probeCycleOf: aWorkbench [
	"One monitor tick that probes, as the running monitor makes one each monitor period."

	aWorkbench system clock advance: aWorkbench settings monitorPeriod + 1 second.
	aWorkbench monitor tick
]

{ #category : 'fixtures' }
GtLWorkbenchBeaconExamples >> signalsIn: aFile [
	^ (GtLBeaconLogReader file: aFile) signals
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> startAndContinueIsALaunchSignal [
	"Start and continue starts the image, then launches the agent on the last conversation: its start and end are launch signals, as those of Continue the conversation are."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 launches are Beacon signals of their own'>
	| aWorkSession aWorkbench anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench lease acquire.
	anOperation := aWorkSession submitOperation: #startAndContinue.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (((self signalsIn: aWorkbench beaconLog file)
				select: [ :each | 
					each correlationKey = anOperation id
						and: [ each isOneShot not and: [ (each isKindOf: GtLStepSignal) not ] ] ])
				collect: [ :each | each class ]) asArray
		equals: {GtLLaunchSignal.
				GtLLaunchSignal}.
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> theBeaconLogSettingTurnsTheFileOffAndOnAgain [
	"Off, the workbench emits and writes nothing, and its operations run as with the log on; on again, the file is appended to. A change of the setting, also through setting:to:, is an operation of the workbench and applies when it has ended: the change that turns the log off is written whole, from its start to its end, and the one that turns it on is not written."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 a setting turns the files off; with Beacon on or off an operation runs the same way'>
	| aWorkSession aWorkbench aFile aCountOn aCountOff theSignals theChange |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	aWorkbench lease acquire.
	aFile := aWorkbench beaconLog file.
	aCountOn := (self signalsIn: aFile) size.
	self assert: (aWorkbench changeSettingAt: #writesBeaconLogs to: 'false') isNil.
	self assert: aWorkbench beaconLog emitter isWriting not.
	self assert: aWorkbench beaconLog emitter isEmittingEnabled not.
	theChange := (self signalsIn: aFile) allButFirst: aCountOn.
	self
		assert: (theChange collect: [ :each | each correlationKey ]) asSet size
		equals: 1.
	self
		assert: ((theChange select: [ :each | each class = GtLOperationSignal ])
				collect: [ :each | each eventName ]) asArray
		equals: #('started' 'ended').
	self call: GtLListWorkSessionsTool new on: aWorkbench.
	self assert: aWorkSession stopAgent isDone.
	self probeCycleOf: aWorkbench.
	aCountOff := (self signalsIn: aFile) size.
	self assert: aCountOff equals: aCountOn + theChange size.
	self assert: (aWorkbench changeSettingAt: #writesBeaconLogs to: 'true') isNil.
	self
		assert: (aWorkbench operationEnvironment workbenchTarget operations
				count: [ :each | each plan kindKey = #changeSetting ])
		equals: 2.
	self assert: aWorkbench beaconLog emitter isWriting.
	self assert: (self signalsIn: aFile) size equals: aCountOff.
	self probeCycleOf: aWorkbench.
	theSignals := self signalsIn: aFile.
	self assert: theSignals last class equals: GtLMonitorCycleSignal.
	self assert: theSignals size equals: aCountOff + 1.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> theLogViewReadsAFileOnlyWhenItsRowIsExpanded [
	"The Log view shows each file with its size, unread: its row's one child reads the file when it is shown, once the row is expanded, and showing the view again reads again only a file that grew since."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 one log file per image start, with the signals of that image''s workbench'>
	| aWorkbench aView theRows aRow aContents theAgain |
	aWorkbench := GtLWorkbenchExamples new request workbench.
	self assert: aWorkbench lease acquire.
	aView := aWorkbench beaconLog gtLogFor: GtPhlowEmptyView new.
	theRows := aView itemsProviderComputation value.
	self assert: theRows size equals: 1.
	aRow := theRows first.
	self assert: (aRow logWhatText endsWith: 'B').
	aContents := aRow logChildren first.
	self assert: aRow isRead not.
	self assert: aContents logChildren notEmpty.
	self assert: aRow isRead.
	self assert: (aContents logWhatText endsWith: ' signals').
	theAgain := aView itemsProviderComputation value.
	self assert: theAgain first == aRow.
	self probeCycleOf: aWorkbench.
	theAgain := aView itemsProviderComputation value.
	self assert: theAgain first ~~ aRow.
	self assert: theAgain first isRead not.
	^ theAgain
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> theReleaseIsSignalledWhileTheLockIsStillHeld [
	"The released line is the last one the workbench writes under its root, written while lease.lock still names it; then the file stops and the lock goes."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 the Beacon log file of the workbench image is written by the lease holder only'>
	| aWorkbench theSeen aLogger |
	aWorkbench := GtLWorkbenchExamples new request workbench.
	self assert: aWorkbench lease acquire.
	theSeen := OrderedCollection new.
	aLogger := GtLBlockLogger new
			block: [ :aSignal | 
				(aSignal isKindOf: GtLLeaseSignal)
					ifTrue: [ theSeen add: aSignal eventName -> aWorkbench lease file exists ] ].
	aLogger startFor: GtLBeaconSignal.
	[ aWorkbench lease release ] ensure: [ aLogger stop ].
	self assert: theSeen asArray equals: {'released' -> true}.
	self assert: aWorkbench lease file exists not.
	self assert: aWorkbench beaconLog emitter isWriting not.
	self
		assert: (self signalsIn: aWorkbench beaconLog file) last eventName
		equals: 'released'.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> theTrashSweepKeepsABeaconFileLeftInTheTrashedFolderOfADelete [
	"A Delete keeps the Beacon files of its work session before its commit point. A Beacon file that is still in the trashed folder when the delete from the trash runs (here: written after a Delete whose finish failed, before the trash sweep finishes it) is kept too: no Beacon file is ever deleted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 the delete of a trashed session folder keeps a Beacon file still in it under the root''s logs'>
	| aWorkSession aWorkbench aTrustFile aDelete aTrashed aLateFile aKept |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkbench := aWorkSession workbench.
	aTrustFile := aWorkSession agentHome / '.claude.json'.
	aTrustFile ensureDelete.
	aTrustFile writeStreamDo: [ :aStream | aStream nextPutAll: '{ not json' ].
	aDelete := aWorkSession delete.
	self assert: aDelete isFailed.
	self assert: aDelete failedStep label equals: 'Remove trust'.
	aTrashed := aWorkbench layout trashDirectory children first.
	aLateFile := (aTrashed / 'logs') ensureCreateDirectory
			/ 'beacon-agent-vm-late.jsonl'.
	aLateFile writeStreamDo: [ :aStream | aStream nextPutAll: '{"late":1}' ].
	aTrustFile ensureDelete.
	aTrustFile writeStreamDo: [ :aStream | aStream nextPutAll: '{}' ].
	self assert: aWorkbench sweepTrash isEmpty.
	self assert: aWorkbench layout trashDirectory children isEmpty.
	aKept := (aWorkbench layout logsDirectory / 'sessions') allChildren
			select: [ :each | each basename = aLateFile basename ].
	self assert: aKept size equals: 1.
	self assert: aKept first contents equals: '{"late":1}'.
	^ aKept first
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> theTrashSweepKeepsTheBeaconFilesOfAFolderWithoutADescriptor [
	"A trashed folder whose descriptor is gone is deleted whole by the trash sweep, but its Beacon files are kept first, under logs/sessions/<its name>/: no Beacon file is ever deleted."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 Beacon logs are on by default, and the application works with them off'>
	| aWorkbench aFolder aBeaconFile aKept |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aFolder := (aWorkbench layout trashDirectory / 'session-without-descriptor')
			ensureCreateDirectory.
	aBeaconFile := (aFolder / 'logs') ensureCreateDirectory
			/ 'beacon-agent-vm-1.jsonl'.
	aBeaconFile writeStreamDo: [ :aStream | aStream nextPutAll: '{}' ].
	self assert: aWorkbench sweepTrash isEmpty.
	self assert: aFolder exists not.
	aKept := aWorkbench layout logsDirectory / 'sessions'
			/ 'session-without-descriptor' / 'beacon-agent-vm-1.jsonl'.
	self assert: aKept exists.
	self assert: aKept contents equals: '{}'.
	^ aKept
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> theWorkbenchDeletesNoBeaconFile [
	"Every Beacon file is kept: the files of earlier starts stay through activation, the sweeps, probe cycles, the release of the lease and a withdrawal; a work session's Beacon files move under the root's logs before its folder goes."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 the workbench deletes none of the Beacon files'>
	| aWorkSession aWorkbench theEarlier aSessionFile theMoved |
	aWorkSession := GtLWorkbenchExamples new createdWorkSession.
	aWorkbench := aWorkSession workbench.
	theEarlier := #('beacon-workbench-vm-earlier.jsonl' 'sessions/session-0000/beacon-agent-vm-0.jsonl')
			collect: [ :each | 
				| aFile |
				aFile := aWorkbench layout logsDirectory resolveString: each.
				aFile parent ensureCreateDirectory.
				aFile
					writeStreamDo: [ :s | 
						s
							nextPutAll: '{}';
							lf ].
				aFile ].
	aSessionFile := aWorkSession directory / 'logs' / 'beacon-agent-vm-1.jsonl'.
	aSessionFile parent ensureCreateDirectory.
	aSessionFile
		writeStreamDo: [ :s | 
			s
				nextPutAll: '{}';
				lf ].
	aWorkbench lease acquire.
	aWorkbench sweepTrash.
	aWorkbench sweepAgentEnvironmentFiles.
	self probeCycleOf: aWorkbench.
	theMoved := aWorkbench beaconLog keepFilesOf: aWorkSession.
	aWorkbench lease withdrawBecause: 'an example'.
	self assert: (theEarlier allSatisfy: [ :each | each exists ]).
	self assert: aWorkbench beaconLog file exists.
	self assert: aSessionFile exists not.
	self
		assert: theMoved asArray
		equals: {aWorkbench layout logsDirectory / 'sessions' / aWorkSession name
					/ 'beacon-agent-vm-1.jsonl'}.
	self assert: theMoved first exists.
	self
		assert: (aWorkbench beaconLog files collect: [ :each | each basename ]) asSet
		equals: #('beacon-workbench-vm-earlier.jsonl' 'beacon-agent-vm-0.jsonl' 'beacon-agent-vm-1.jsonl')
				asSet , {aWorkbench beaconLog file basename}.
	self
		assert: ((self signalsIn: aWorkbench beaconLog file) collect: [ :each | each eventName ])
				asArray last
		equals: 'withdrawn'.
	^ aWorkbench
]

{ #category : 'examples' }
GtLWorkbenchBeaconExamples >> twoWorkbenchObjectsOfOneVmSessionWriteTheirOwnBeaconFiles [
	"A workbench object's Beacon file is named by the instance part of its ids as well as its VM session: the second object that took the stale lease over writes its own file, which starts with its taken line, while the first one's emitter still writes to its file. Every line of both files reads back as a signal, once."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 two workbench objects of one VM session on one root write one Beacon file each, and no line is lost, corrupt or written twice'>
	| theWorkbenches aFirst aSecond theFirstLines theSecondSignals |
	theWorkbenches := GtLWorkbenchOneWriterExamples new
			secondWorkbenchObjectThatTookTheStaleLeaseOver.
	aFirst := theWorkbenches first.
	aSecond := theWorkbenches second.
	self call: GtLListWorkSessionsTool new on: aFirst.
	self call: GtLListWorkSessionsTool new on: aSecond.
	self assert: aFirst beaconLog file ~= aSecond beaconLog file.
	theSecondSignals := self signalsIn: aSecond beaconLog file.
	self
		assert: (theSecondSignals collect: [ :each | each eventName ]) asArray
		equals: #('taken' 'toolCall' 'toolCallEnded').
	self
		assert: ((theSecondSignals first data at: 'previous') at: 'holderId')
		equals: aFirst lease holderId.
	theFirstLines := aFirst beaconLog file contents lines.
	self
		assert: (self signalsIn: aFirst beaconLog file) size
		equals: theFirstLines size.
	self assert: theFirstLines asSet size equals: theFirstLines size.
	self
		assert: (self signalsIn: aFirst beaconLog file) last eventName
		equals: 'toolCallEnded'.
	^ theWorkbenches
]
