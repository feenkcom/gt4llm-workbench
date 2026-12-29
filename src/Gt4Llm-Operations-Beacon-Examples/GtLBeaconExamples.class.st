"
I test Beacon as an optional second record of the operations: their signals, the log files that keep them and how those are read back.

They cover:
- signals: every operation event is a signal stamped with the event's time, and a kind may have a signal class of its own
- reading back: a log file is read with GT's reader and grouped per operation, also when two operations interleave ({{gtMethod:GtLBeaconExamples>>#aBeaconLogIsReadBackByGtsReaderAndGroupedPerOperation}})
- optional: Beacon on, off or absent gives the same operation and the same journal, and a failing logger fails nothing ({{gtMethod:GtLBeaconExamples>>#beaconOnOffOrAbsentGivesTheSameOperation}})
- log files: each takes only the signals of its own origins ({{gtMethod:GtLBeaconExamples>>#aLogFileTakesOnlyTheSignalsOfItsOrigins}}), a start appends, and a file that cannot be opened is opened by the next start
- the tolerant reader: it reads past a torn line, a line torn inside a character and a signal class the image does not have
- other signals: a call around a block signals its start and end, and a change a read-only host refuses is no host call

The operations run in the environments of my superclass {{gtClass:GtLOperationExampleFixtures}}, on fake hosts, and the log files are in a memory file system.

{{gtExample:GtLBeaconExamples>>#aBeaconLogIsReadBackByGtsReaderAndGroupedPerOperation|codeExpanded=false|previewExpanded=true|previewHeight=200}}

{{gtExample:GtLBeaconExamples>>#theTolerantReaderReadsPastATornLineAndAnUnknownClass|codeExpanded=false|previewExpanded=true|previewShow=#gtProblemsFor:|previewHeight=150}}
"
Class {
	#name : 'GtLBeaconExamples',
	#superclass : 'GtLOperationExampleFixtures',
	#category : 'Gt4Llm-Operations-Beacon-Examples-Log',
	#package : 'Gt4Llm-Operations-Beacon-Examples',
	#tag : 'Log'
}

{ #category : 'examples' }
GtLBeaconExamples >> aBeaconLogIsReadBackByGtsReaderAndGroupedPerOperation [
	"Two operations interleave: the second runs while the first waits. The log file has one signal per event, stamped with the event's time, and the grouper keeps each operation's steps under it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 every operation event is also a Beacon signal, written to the log file of the image'>
	| anEnvironment anEmitter aFile aFirst aSecond isOpen theSignals aGrouper |
	anEnvironment := self forkingEnvironment.
	anEmitter := GtLBeaconEmitter origin: anEnvironment.
	anEnvironment subscribe: anEmitter.
	aFile := FileSystem memory root / 'logs' / 'beacon-launcher-vm1.jsonl'.
	isOpen := false.
	anEmitter writeTo: aFile.
	[ aFirst := anEnvironment runner
			submit: (self
					planOn: (self target: 'a' in: anEnvironment)
					with: {GtLBlockAction label: 'Prepare' do: [ :aStep | aStep decided: 'prepared' ].
							GtLBlockAction
								label: 'Wait for the other operation'
								do: [ :aStep | 
									aStep
										waitFor: 'the gate'
										until: [ isOpen ]
										timeout: 3 seconds ]}).
	self waitUntil: [ aFirst stepRuns second state = #running ].
	aSecond := anEnvironment runner
			submit: (self
					planOn: (self target: 'b' in: anEnvironment)
					with: {GtLBlockAction label: 'Only step' do: [ :aStep |  ]}).
	self waitForTheEndOf: aSecond.
	isOpen := true.
	self waitForTheEndOf: aFirst ] ensure: [ anEmitter stopWriting ].
	theSignals := (GtBeaconJsonLogReader new
			filename: aFile;
			load)
			select: [ :each | 
				(each isKindOf: GtLBeaconSignal)
					and: [ {aFirst id.
							aSecond id} includes: each correlationKey ] ].
	self assert: theSignals size equals: aFirst events size + aSecond events size.
	self assert: (theSignals first dataAt: 'planDigest') equals: aFirst plan digest.
	self
		assert: ((theSignals detect: [ :each | each eventName = 'stepEnded' ]) dataAt: 'step')
		equals: 1.
	self
		assert: ((theSignals select: [ :each | each correlationKey = aFirst id ])
				collect: [ :each | each timestamp ]) asArray
		equals: (aFirst events collect: [ :each | each time ]) asArray.
	aGrouper := GtLEventsGrouper new.
	aGrouper processAll: theSignals.
	self assert: aGrouper rootEvents size equals: 2.
	self assert: (aGrouper eventOf: aFirst id) subEvents size equals: 2.
	self assert: (aGrouper eventOf: aSecond id) subEvents size equals: 1.
	self assert: (aGrouper eventOf: aFirst id) isEnded.
	^ aGrouper
]

{ #category : 'examples' }
GtLBeaconExamples >> aCallSignalPairsItsStartAndEndAroundItsBlock [
	"A call answers its block's value between a start and an end signal; a failing block still ends its call, as failed, and its error passes on."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 Beacon signals of calls that are not operations: their start, end, duration and outcome'>
	| theSignals anAnswer anError aGrouper |
	theSignals := OrderedCollection new.
	anAnswer := GtLExampleSignal
			key: 'mcp-1'
			event: 'toolCall'
			data: (Dictionary new at: 'tool' put: 'example'; yourself)
			around: [ 42 ]
			emit: [ :aSignal | theSignals add: aSignal ].
	self assert: anAnswer equals: 42.
	anError := [ GtLExampleSignal
			key: 'mcp-2'
			event: 'toolCall'
			data: Dictionary new
			around: [ self error: 'no such example' ]
			emit: [ :aSignal | theSignals add: aSignal ].
		nil ] on: Error do: [ :each | each messageText ].
	self assert: anError equals: 'no such example'.
	self
		assert: (theSignals collect: [ :each | each eventName ]) asArray
		equals: #('toolCall' 'toolCallEnded' 'toolCall' 'toolCallEnded').
	self assert: (theSignals second dataAt: 'outcome') equals: 'done'.
	self assert: (theSignals last dataAt: 'outcome') equals: 'failed: Error'.
	self assert: ((theSignals second dataAt: 'milliseconds') isKindOf: Integer).
	aGrouper := GtLEventsGrouper new processAll: theSignals; yourself.
	self assert: (aGrouper rootEvents collect: [ :each | each isEnded ]) asArray equals: #(true true).
	^ aGrouper
]

{ #category : 'examples' }
GtLBeaconExamples >> aChangeTheReadOnlyHostRefusesIsNoHostCall [
	"Planning asks a read-only host: the change it refuses is signalled by its gate, never as a host call that ran and failed."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 Beacon signals of calls that are not operations: their start, end, duration and outcome'>
	| aHost theSignals aLogger aResult |
	aHost := (GtLFakeHost on: GtLHost macOS) asReadOnly.
	theSignals := OrderedCollection new.
	aLogger := GtLBlockLogger new block: [ :aSignal | theSignals add: aSignal ].
	aLogger startFor: GtLBeaconSignal.
	[ aResult := [ aHost processes change: #runCommand do: [ 42 ] ]
			on: GtLReadOnlyHostRefusal
			do: [ :anError | anError return: #refused ] ] ensure: [ aLogger stop ].
	self assert: aResult equals: #refused.
	self assert: theSignals isEmpty.
	^ aHost
]

{ #category : 'examples' }
GtLBeaconExamples >> aFailingLoggerDoesNotFailTheOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 a failing logger is a subscriber problem'>
	| anEnvironment anEmitter aLogger anOperation aSignal |
	anEnvironment := self environment.
	anEmitter := GtLBeaconEmitter origin: anEnvironment.
	anEnvironment subscribe: anEmitter.
	aLogger := GtLFailingLogger new.
	aLogger startFor: GtLBeaconSignal.
	[ anOperation := anEnvironment runner
			submit: (self
					planOn: (self target: 'a' in: anEnvironment)
					with: {GtLBlockAction label: 'Only step' do: [ :aStep |  ]}).
	aSignal := anEmitter
			emit: (GtLExampleNormalSignal
					key: 'monitor'
					event: 'cycle'
					data: Dictionary new) ] ensure: [ aLogger stop ].
	self assert: anOperation isDone.
	self
		assert: anEnvironment subscriberProblems size
		equals: anOperation events size.
	self
		assert: anEnvironment subscriberProblems first
		equals: 'GtLBeaconEmitter: the logger fails'.
	self assert: aSignal origin == anEnvironment.
	self assert: anEmitter problems asArray equals: #('Error: the logger fails').
	^ anOperation
]

{ #category : 'examples' }
GtLBeaconExamples >> aKindWithItsOwnSignalClassStartsAndEndsWithIt [
	"A client tells its emitter a signal class for some kinds; their operations start and end with it, their steps as any other."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 the operations of some kinds are Beacon signals of their own'>
	| anEnvironment anEmitter aRecorder anOperation |
	anEnvironment := self environment.
	anEmitter := GtLBeaconEmitter origin: anEnvironment.
	anEmitter signalClass: GtLExampleOperationSignal forKinds: #(#example).
	anEnvironment subscribe: anEmitter.
	aRecorder := GtLEventsGrouper new.
	anOperation := self
			recordSignalsInto: aRecorder
			during: [ anEnvironment runner
					submit: (self
							planOn: (self target: 'a' in: anEnvironment)
							with: {GtLBlockAction label: 'Only step' do: [ :aStep |  ]}) ].
	self assert: anOperation isDone.
	self
		assert: ((aRecorder eventOf: anOperation id) eventStartedSignal
				isKindOf: GtLExampleOperationSignal).
	self
		assert: ((aRecorder eventOf: anOperation id) endSignal
				isKindOf: GtLExampleOperationSignal).
	self
		assert: ((aRecorder eventOf: anOperation id) subEvents asArray first eventStartedSignal
				isKindOf: GtLStepSignal).
	^ aRecorder
]

{ #category : 'examples' }
GtLBeaconExamples >> aLastLineTornInsideACharacterIsAProblemOfThatLineOnly [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 a Beacon file is read back tolerantly'>
	| aFile aSignal aLine aReader |
	aFile := FileSystem memory root / 'operations.jsonl'.
	aSignal := GtLOperationNoteSignal
			key: 'ag-vm2-1'
			event: 'note'
			data: (Dictionary new
					at: 'text' put: 'gr' , (String with: (Character value: 252)) , 'n';
					yourself).
	aLine := (String streamContents: [ :s | GtBeaconJsonSignalSerializer new serializeSignal: aSignal on: s logger: nil ]) utf8Encoded.
	aFile
		binaryWriteStreamDo: [ :s |
			s
				nextPutAll: aLine;
				nextPut: 10;
				nextPutAll: (aLine copyFrom: 1 to: (aLine indexOf: 16rC3)) ].
	aReader := GtLBeaconLogReader file: aFile.
	self assert: aReader signals size equals: 1.
	self assert: (aReader signals first dataAt: 'text') equals: 'gr' , (String with: (Character value: 252)) , 'n'.
	self assert: aReader problems asArray equals: #('line 2 is not valid UTF-8 (a torn line?)').
	^ aReader
]

{ #category : 'examples' }
GtLBeaconExamples >> aLogEventOfAShortCallShowsItsViews [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 every view of an event of the Beacon log renders, also for a call shorter than a millisecond'>
	| anEvent |
	anEvent := self aCallSignalPairsItsStartAndEndAroundItsBlock rootEvents first.
	(anEvent class allSelectors
		select: [ :each | (anEvent class lookupSelector: each) hasPragmaNamed: #gtView ])
		do: [ :each | GtLHostExamples new assertView: each of: anEvent ].
	^ anEvent
]

{ #category : 'examples' }
GtLBeaconExamples >> aLogFileTakesOnlyTheSignalsOfItsOrigins [
	"Two emitters in one image, as a client and an example's client: each file takes the signals of its own origin and of the hosts it accepts, never the other's."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 one log file per image start, with the signals of that image''s workbench'>
	| aMine anOther aHost aFileSystem theMine theOther |
	aFileSystem := FileSystem memory.
	aMine := GtLBeaconEmitter origin: #mine.
	anOther := GtLBeaconEmitter origin: #other.
	aHost := GtLFakeHost on: GtLHost macOS.
	aMine accept: aHost.
	aMine writeTo: aFileSystem / 'logs' / 'mine.jsonl'.
	anOther writeTo: aFileSystem / 'logs' / 'other.jsonl'.
	[ aMine emit: (GtLExampleNormalSignal key: 'monitor' event: 'cycle' data: Dictionary new).
	anOther emit: (GtLExampleSignal key: 'lease' event: 'taken' data: Dictionary new).
	GtLHostCallSignal
		signalChangeOf: #ensureFolder
		by: aHost files
		during: [ nil ] ]
		ensure: [ aMine stopWriting.
			anOther stopWriting ].
	theMine := (GtLBeaconLogReader file: aFileSystem / 'logs' / 'mine.jsonl') signals.
	theOther := (GtLBeaconLogReader file: aFileSystem / 'logs' / 'other.jsonl') signals.
	self
		assert: (theMine collect: [ :each | each class ]) asArray
		equals: {GtLExampleNormalSignal. GtLHostCallSignal. GtLHostCallSignal}.
	self assert: (theOther collect: [ :each | each class ]) asArray equals: {GtLExampleSignal}.
	self assert: (theMine second dataAt: 'intent') equals: 'ensureFolder'.
	^ theMine
]

{ #category : 'examples' }
GtLBeaconExamples >> aLogFileThatCannotBeOpenedIsOpenedAgainByTheNextStart [
	"A folder stands where the file goes: the start fails and the file is not running, so the next start, once the folder is gone, writes."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 a failing logger is a subscriber problem'>
	| aFile anEmitter theFirst |
	aFile := FileSystem memory root / 'logs' / 'beacon-workbench-vm1.jsonl'.
	aFile ensureCreateDirectory.
	anEmitter := GtLBeaconEmitter origin: #mine.
	theFirst := [ anEmitter writeTo: aFile.
		#opened ] on: Error do: [ :anError | anError return: #failed ].
	self assert: theFirst equals: #failed.
	self assert: anEmitter isWriting not.
	aFile ensureDeleteAll.
	anEmitter writeTo: aFile.
	self assert: anEmitter isWriting.
	anEmitter
		emit: (GtLExampleSignal
				key: 'lease'
				event: 'taken'
				data: Dictionary new).
	anEmitter stopWriting.
	self
		assert: ((GtLBeaconLogReader file: aFile) signals collect: [ :each | each eventName ])
				asArray
		equals: #('taken').
	^ aFile
]

{ #category : 'examples' }
GtLBeaconExamples >> aStartedLogFileAppends [
	"A log file is started again after a stop (an activation again in the same VM session): it appends, it never overwrites what it wrote."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 the workbench deletes no Beacon file'>
	| anEmitter aFile |
	aFile := FileSystem memory root / 'logs' / 'beacon-workbench-vm1.jsonl'.
	anEmitter := GtLBeaconEmitter origin: #mine.
	anEmitter writeTo: aFile.
	anEmitter emit: (GtLExampleSignal key: 'lease' event: 'taken' data: Dictionary new).
	anEmitter stopWriting.
	anEmitter writeTo: aFile.
	anEmitter emit: (GtLExampleSignal key: 'lease' event: 'released' data: Dictionary new).
	anEmitter stopWriting.
	self
		assert: ((GtLBeaconLogReader file: aFile) signals collect: [ :each | each eventName ]) asArray
		equals: #('taken' 'released').
	^ aFile
]

{ #category : 'examples' }
GtLBeaconExamples >> beaconOnOffOrAbsentGivesTheSameOperation [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-17.5 with Beacon on, off or absent, an operation runs the same way and its journal is the same'>
	| theRuns |
	theRuns := {true.
			false.
			nil}
			collect: [ :aSetting | 
				| anEnvironment anEmitter anOperation aTarget |
				anEnvironment := self environment.
				aSetting
					ifNotNil: [ anEmitter := GtLBeaconEmitter origin: anEnvironment.
						aSetting ifFalse: [ anEmitter disableEmitting ].
						anEnvironment subscribe: anEmitter ].
				aTarget := self target: 'a' in: anEnvironment.
				anOperation := anEnvironment runner
						submit: (self
								planOn: aTarget
								with: {GtLBlockAction label: 'One' do: [ :aStep |  ].
										GtLBlockAction label: 'Two' do: [ :aStep | aStep failWith: 'no' ]}).
				{(anOperation events collect: [ :each | each name ]) asArray.
					anOperation summary.
					aTarget journal lines size} ].
	self assert: theRuns asSet size equals: 1.
	^ theRuns
]

{ #category : 'fixtures' }
GtLBeaconExamples >> recordSignalsInto: aGrouper during: aBlock [
	"The framework signals emitted while aBlock runs, grouped as they come; answers aBlock's value."

	| aLogger aValue |
	aLogger := GtLBlockLogger new block: [ :aSignal | aGrouper process: aSignal ].
	aLogger startFor: GtLBeaconSignal.
	[ aValue := aBlock value ] ensure: [ aLogger stop ].
	^ aValue
]

{ #category : 'fixtures' }
GtLBeaconExamples >> target: aName in: anEnvironment [
	^ GtLOperationTarget
		id: aName
		environment: anEnvironment
		journal: (GtLJournal file: (anEnvironment host fileAt: (GtLLocation root: 'journals' path: aName , '.jsonl')))
		factSource: GtLBlockFactSource new
]

{ #category : 'examples' }
GtLBeaconExamples >> theTolerantReaderReadsPastATornLineAndAnUnknownClass [
	<gtExample>
	<return: #GtLBeaconLogReader>
	<gtLRequirement: 'agent-workbench/request-17.5 a Beacon file is read back tolerantly'>
	| aFile aSignal aReader theSignals |
	aFile := FileSystem memory root / 'operations.jsonl'.
	aSignal := GtLOperationNoteSignal
			key: 'ag-vm2-1'
			event: 'stepChecked'
			data: (Dictionary new
					at: 'reason' put: 'a | b';
					at: 'step' put: 2;
					yourself).
	aFile
		writeStreamDo: [ :s | 
			GtBeaconJsonSignalSerializer new serializeSignal: aSignal on: s logger: nil.
			s lf.
			s
				nextPutAll: '{"signalClass":"GtLNoSuchSignal","timestamp":"2026-12-18T10:00:00+00:00","processId":"p","message":"m"}';
				lf.
			s nextPutAll: '{"signalClass":"GtLOperationNoteSignal","timest' ].
	aReader := GtLBeaconLogReader file: aFile.
	theSignals := aReader signals.
	self assert: theSignals size equals: 1.
	self assert: (theSignals first dataAt: 'reason') equals: 'a | b'.
	self assert: (theSignals first dataAt: 'step') equals: 2.
	self assert: aReader problems size equals: 2.
	^ aReader
]
