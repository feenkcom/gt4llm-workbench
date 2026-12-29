"
I am the Beacon log of a workbench: the emitter of its Beacon signals ({{gtClass:GtLBeaconEmitter}}), the log files under its root, and their readers for my Log view.

My emitter emits the signals of the workbench and of its operations, and the host calls of its hosts, once the workbench took its lease ({{gtMethod:GtLWorkbenchBeaconLog>>#startEmitter}}). While the workbench holds the lease, it follows the setting writesBeaconLogs ({{gtMethod:GtLWorkbenchBeaconLog>>#applySetting}}): on, it emits and appends to this workbench object's file ({{gtMethod:GtLWorkbenchBeaconLog>>#file}}); off, it neither emits nor writes. Without the lease it still emits but writes nothing under the root. A file that cannot be written is a problem of the emitter, never an error of the caller.

The workbench deletes no Beacon file: before a work session's folder goes, its Beacon files move to `logs/sessions/<name>/` under the root ({{gtMethod:GtLWorkbenchBeaconLog>>#keepFilesOf:}}). A reader of a file is kept while the file has the size and time it had when read, so my Log view parses again only a file that changed ({{gtMethod:GtLWorkbenchBeaconLog>>#readers}}).
"
Class {
	#name : 'GtLWorkbenchBeaconLog',
	#superclass : 'Object',
	#instVars : [
		'workbench',
		'readers',
		'emitter',
		'emitterEnvironment'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLWorkbenchBeaconLog class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'emitting' }
GtLWorkbenchBeaconLog >> applySetting [
	"While my workbench holds its lease, the log follows writesBeaconLogs: on, the emitter emits and appends to my file; off, it emits and writes nothing. Without the lease nothing is written under the root. A file that cannot be written is a problem of the emitter and stops nothing. Answers the emitter, nil before the lease was first taken."

	| anEmitter |
	anEmitter := self emitter.
	workbench lease state = #held
		ifFalse: [ anEmitter ifNotNil: [ anEmitter stopWriting ].
			^ anEmitter ].
	anEmitter ifNil: [ anEmitter := self startEmitter ].
	workbench settings writesBeaconLogs
		ifTrue: [ anEmitter enableEmitting.
			[ anEmitter writeTo: self file ]
				on: Error
				do: [ :anError | 
					anEmitter noteProblem: anError.
					anError return: nil ] ]
		ifFalse: [ anEmitter
				disableEmitting;
				stopWriting ].
	^ anEmitter
]

{ #category : 'emitting' }
GtLWorkbenchBeaconLog >> emit: aSignal [
	"Through my emitter, once the lease was taken; nothing before. Answers aSignal."

	self emitter ifNotNil: [ :anEmitter | anEmitter emit: aSignal ].
	^ aSignal
]

{ #category : 'emitting' }
GtLWorkbenchBeaconLog >> emitter [
	"The Beacon emitter of my workbench, once its lease was taken; nil before. It is started in my workbench's operation environment, which is made once and kept across image starts (GtLWorkbench>>#resetAfterImageStart sends it startNewVmSession:), so the same emitter serves every VM session; only an environment other than the one it started in answers nil."

	workbench hasOperationEnvironment ifFalse: [ ^ nil ].
	^ emitterEnvironment == workbench operationEnvironment
		ifTrue: [ emitter ]
		ifFalse: [ nil ]
]

{ #category : 'files' }
GtLWorkbenchBeaconLog >> file [
	"This workbench object's file: one per role, VM session and the instance part of its operation environment's ids (GtLOperationIds>>#instance, which every id they give carries, a work session operation's too), appended to after an activation again. Two workbench objects of one VM session on one root, such as one that took the other's stale lease over, never write one file."

	^ workbench layout logsDirectory
		/ ('beacon-workbench-' , workbench operationVmSession , '-'
				, workbench operationEnvironment ids instance , '.jsonl')
]

{ #category : 'files' }
GtLWorkbenchBeaconLog >> files [
	"Every Beacon log file under the root, the workbench image's and those kept from work sessions, newest first."

	| theDirectory |
	theDirectory := workbench layout logsDirectory.
	theDirectory exists ifFalse: [ ^ #() ].
	^ ((theDirectory allChildren
		select: [ :each | 
			each isFile
				and: [ (each basename beginsWith: 'beacon-') and: [ each extension = 'jsonl' ] ] ])
		asSortedCollection: [ :a :b | 
			a modificationTime > b modificationTime
				or: [ a modificationTime = b modificationTime and: [ a basename >= b basename ] ] ])
		asArray
]

{ #category : 'files' }
GtLWorkbenchBeaconLog >> filesIn: aWorkSession [
	"The Beacon files of a work session's logs."

	^ self filesInFolder: aWorkSession directory
]

{ #category : 'files' }
GtLWorkbenchBeaconLog >> filesInFolder: aSessionFolder [
	| aLogs |
	aLogs := aSessionFolder / 'logs'.
	aLogs exists ifFalse: [ ^ #() ].
	^ aLogs files
		select: [ :each | (each basename beginsWith: 'beacon-') and: [ each extension = 'jsonl' ] ]
]

{ #category : 'views' }
GtLWorkbenchBeaconLog >> gtEmitterFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Emitter';
		priority: 20;
		question: 'Does this workbench emit and write its Beacon signals now, into which file, and with which problems?';
		items: [ {{'Emitter'.
					self emitter ifNil: [ 'none: the lease was never taken' ].
					self emitter}.
				{'Emits'.
					self emitter
						ifNil: [ false ]
						ifNotNil: [ :anEmitter | anEmitter isEmittingEnabled ].
					self emitter}.
				{'Writes'.
					self emitter
						ifNil: [ false ]
						ifNotNil: [ :anEmitter | anEmitter isWriting ].
					self emitter}.
				{'File'.
					workbench hasOperationEnvironment
						ifTrue: [ self file fullName ]
						ifFalse: [ '' ].
					self emitter}.
				{'Problems'.
					self emitter ifNil: [ #() ] ifNotNil: [ :anEmitter | anEmitter problems ].
					self emitter}} ];
		column: 'What'
			text: [ :each | each first ]
			width: 120;
		column: 'Value' text: [ :each | each second asString ];
		send: [ :each | each last ];
		actionUpdateButton
]

{ #category : 'views' }
GtLWorkbenchBeaconLog >> gtLogFor: aView [
	<gtView>
	^ aView columnedTree
		title: 'Log';
		priority: 10;
		question: 'What did this workbench image do, signal by signal: which operations and steps ran how long, which MCP tool calls, host calls, lease and port changes and monitor cycles happened? One Beacon log file per start of the workbench image, newest first, with its size; its signals, grouped per operation and call, are read when its row is expanded.';
		items: [ self readers ];
		children: [ :each | each logChildren ];
		column: 'Time'
			text: [ :each | each logTimeText ]
			width: 110;
		column: 'Signal'
			text: [ :each | each logSignalText ]
			width: 220;
		column: 'Key'
			text: [ :each | each logKeyText ]
			width: 200;
		column: 'What' text: [ :each | each logWhatText ];
		column: 'Duration'
			text: [ :each | each logDurationText ]
			width: 80;
		actionUpdateButton
]

{ #category : 'files' }
GtLWorkbenchBeaconLog >> keepFilesInFolder: aSessionFolder named: aName [
	"The Beacon files of the logs of a work session folder (in place, or in the trash) move to logs/sessions/<aName>/ under the root, a name already there getting a unique suffix. Answers the files moved."

	| theFiles aDirectory |
	theFiles := self filesInFolder: aSessionFolder.
	theFiles ifEmpty: [ ^ #() ].
	aDirectory := workbench system host
			ensureFolder: workbench layout logsDirectory / 'sessions' / aName.
	^ theFiles
		collect: [ :each | 
			| aTarget |
			aTarget := aDirectory / each basename.
			aTarget exists
				ifTrue: [ aTarget := aDirectory
							/ (each basenameWithoutExtension , '-' , UUID new asString36 , '.jsonl') ].
			workbench system host rename: each to: aTarget.
			aTarget ]
]

{ #category : 'files' }
GtLWorkbenchBeaconLog >> keepFilesOf: aWorkSession [
	"Every Beacon file is kept (the workbench deletes none): before its folder goes, the Beacon files of a work session's logs move to logs/sessions/<name>/ under the root. Answers the files moved."

	^ self
		keepFilesInFolder: aWorkSession directory
		named: aWorkSession name asString
]

{ #category : 'printing' }
GtLWorkbenchBeaconLog >> printOn: aStream [
	super printOn: aStream.
	aStream
		nextPutAll: ' (';
		print: self files size;
		nextPutAll: ' files)'
]

{ #category : 'reading' }
GtLWorkbenchBeaconLog >> readers [
	"A reader per Beacon log file (files), kept while its file has the size and modification time it had when read, so that the Log view parses again only a file that changed."

	| theOld theReaders |
	theOld := readers ifNil: [ Dictionary new ].
	theReaders := Dictionary new.
	^ self files
		collect: [ :each | 
			| aReader |
			aReader := theOld
					at: each fullName
					ifPresent: [ :anOld | anOld isCurrent ifTrue: [ anOld ] ifFalse: [ nil ] ]
					ifAbsent: [ nil ].
			aReader ifNil: [ aReader := GtLBeaconLogReader file: each ].
			theReaders at: each fullName put: aReader.
			readers := theReaders.
			aReader ]
]

{ #category : 'initialization' }
GtLWorkbenchBeaconLog >> setWorkbench: aWorkbench [
	workbench := aWorkbench
]

{ #category : 'emitting' }
GtLWorkbenchBeaconLog >> startEmitter [
	"The emitter emits the signals of my workbench and of its operations; its file takes them and the host calls of its hosts. The operations that launch an agent (the kinds whose arguments are a GtLAgentLaunch) start and end with launch signals. A change of the settings applies writesBeaconLogs at once."

	| anEmitter |
	anEmitter := GtLBeaconEmitter origin: workbench.
	anEmitter
		accept: workbench system host;
		accept: workbench operationEnvironment host;
		signalClass: GtLLaunchSignal
			forKinds: #(#newConversation #continueConversation #startAndContinue).
	workbench operationEnvironment subscribe: anEmitter.
	emitter := anEmitter.
	emitterEnvironment := workbench operationEnvironment.
	workbench announcer weak
		when: GtLWorkbenchSettingsChanged
		send: #applySetting
		to: self.
	^ anEmitter
]

{ #category : 'emitting' }
GtLWorkbenchBeaconLog >> stopWriting [
	"The file is closed; the emitter stays and emits."

	self emitter ifNotNil: [ :anEmitter | anEmitter stopWriting ]
]

{ #category : 'accessing' }
GtLWorkbenchBeaconLog >> workbench [
	^ workbench
]
