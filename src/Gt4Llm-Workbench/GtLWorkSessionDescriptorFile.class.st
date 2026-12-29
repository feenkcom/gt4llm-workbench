"
I am `session.json` of one work session as this workbench image last read or wrote it: the descriptor then ({{gtClass:GtLWorkSessionDescriptor}}), the base of the next merge, and the stamp of the file then, which a rescan compares ({{gtMethod:GtLWorkSessionDescriptorFile class>>#stampIn:}}).

A write ({{gtMethod:GtLWorkSessionDescriptorFile>>#write}}, under the work session's mutex: {{gtMethod:GtLWorkSession>>#writeDescriptor}}) reads the file again and merges per key what another writer wrote since my base ({{gtClass:GtLPersistedMerge}}): the value on disk wins unless the work session changed it, and the conversations merge one by one. The work session says what its slots are as a descriptor and takes a key from one ({{gtMethod:GtLWorkSession>>#asDescriptor}}, {{gtMethod:GtLWorkSession>>#take:from:}}).

- Only the lease holder writes. A write refused for the lease fails the operation step that asked for it ({{gtMethod:GtLWorkSession>>#failStepWithoutTheLease}}); outside a step (the monitor, a view) it is skipped and answers my base ({{gtMethod:GtLWorkbenchOneWriterExamples>>#aWriteWithoutTheLeaseFailsAStepAndIsSkippedOutsideOne}}).
- A file of a newer format, or one that does not read, is another writer's and is never written over: a newer one fails the write, one that does not read is the work session's Descriptor problem, and the write is skipped. What the person did not ask for, such as an agent event, the image's end or the monitor's adoption, is written with {{gtMethod:GtLWorkSessionDescriptorFile>>#writeUnlessReadOnly}}, which leaves a file of a newer format as it is without an error.
- Once the work session's folder went to the trash nothing is written: a late writer would bring the folder back.
"
Class {
	#name : 'GtLWorkSessionDescriptorFile',
	#superclass : 'Object',
	#instVars : [
		'workSession',
		'descriptor',
		'stamp'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkSessionDescriptorFile class >> stampIn: aDirectory [
	"What tells a rescan that session.json changed since it was last read or written: its modification time and size, or nil without a file."

	| aFile |
	aFile := aDirectory / GtLWorkSessionDescriptor fileName.
	aFile exists ifFalse: [ ^ nil ].
	^ {aFile modificationTime.
		aFile size}
]

{ #category : 'instance creation' }
GtLWorkSessionDescriptorFile class >> workSession: aWorkSession [
	^ self new setWorkSession: aWorkSession
]

{ #category : 'accessing' }
GtLWorkSessionDescriptorFile >> descriptor [
	"The descriptor as this image last read or wrote it, or nil before."

	^ descriptor
]

{ #category : 'accessing' }
GtLWorkSessionDescriptorFile >> descriptor: aDescriptor [
	"A descriptor read from the file, applied to the work session: the base of the next merge."

	descriptor := aDescriptor
]

{ #category : 'views' }
GtLWorkSessionDescriptorFile >> fileRows [
	| aStampNow |
	aStampNow := workSession directory
			ifNotNil: [ :aDirectory | self class stampIn: aDirectory ].
	^ {{'File'.
			workSession directory
				ifNil: [ 'none yet' ]
				ifNotNil: [ :aDirectory | (aDirectory / GtLWorkSessionDescriptor fileName) fullName ].
			workSession directory}.
		{'Stamp when last read or written'.
			stamp printString.
			stamp}.
		{'Stamp now'.
			aStampNow printString.
			aStampNow}.
		{'Read again at the next scan'.
			(stamp isNil or: [ stamp ~= aStampNow ]) printString.
			aStampNow}.
		{'Read-only (newer format)'.
			self isReadOnly printString.
			descriptor}.
		{'This image may write it'.
			self mayWrite printString.
			workSession problems}}
]

{ #category : 'views' }
GtLWorkSessionDescriptorFile >> gtDescriptorFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Descriptor';
		priority: 10;
		question: 'What does session.json persist for this work session, as this image last read or wrote it?';
		aptitude: BrGlamorousCodeEditorAptitude;
		styler: [ JSONParser gtStyler ];
		text: [ descriptor
				ifNil: [ 'No session.json yet: Create writes it after the session folder.' ]
				ifNotNil: [ self jsonText ] ];
		actionButtonIcon: BrGlamorousVectorIcons tree
			id: #'descriptor-inspect-json'
			tooltip: 'Inspect the parsed JSON (a dictionary)'
			action: [ :aButton | 
				descriptor
					ifNotNil: [ aButton phlow spawnObject: (GtLCanonicalJson read: self jsonText) ] ];
		actionButtonIcon: BrGlamorousVectorIcons inspect
			id: #'descriptor-inspect-model'
			tooltip: 'Inspect the descriptor object behind the JSON'
			action: [ :aButton | descriptor ifNotNil: [ aButton phlow spawnObject: descriptor ] ];
		actionButtonLabel: 'Spec'
			tooltip: 'Inspect the spec the descriptor persists'
			action: [ :aButton | descriptor ifNotNil: [ aButton phlow spawnObject: descriptor spec ] ];
		actionUpdateButton;
		updateWhen: GtLWorkSessionChanged in: [ workSession announcer ]
]

{ #category : 'views' }
GtLWorkSessionDescriptorFile >> gtFileFor: aView [
	<gtView>
	^ aView columnedList
		title: 'File';
		priority: 20;
		question: 'Does session.json on disk still match what this image last read or wrote, and may this image write it?';
		items: [ self fileRows ];
		column: 'What'
			text: [ :each | each first ]
			width: 160;
		column: 'Value' text: [ :each | each second ];
		send: [ :each | each last ];
		actionUpdateButton
]

{ #category : 'testing' }
GtLWorkSessionDescriptorFile >> isReadOnly [
	^ descriptor notNil and: [ descriptor isReadOnly ]
]

{ #category : 'accessing' }
GtLWorkSessionDescriptorFile >> jsonText [
	^ GtLCanonicalJson textOf: descriptor asDictionary
]

{ #category : 'testing' }
GtLWorkSessionDescriptorFile >> mayWrite [
	^ workSession isBeingDeleted not
		and: [ workSession workbench mayWrite
				and: [ workSession problems hasUnreadableDescriptor not ] ]
]

{ #category : 'writing' }
GtLWorkSessionDescriptorFile >> mergeFrom: aDescriptorOnDisk [
	"Per key of the descriptor's dictionary: the value on disk wins unless the work session changed it since my base. The conversations merge one by one."

	descriptor
		ifNotNil: [ ((GtLPersistedMerge
				keysWhereDisk: aDescriptorOnDisk asDictionary
				changedOver: descriptor asDictionary
				mine: workSession asDescriptor asDictionary) copyWithout: 'conversations')
				do: [ :aKey | workSession take: aKey from: aDescriptorOnDisk ] ].
	workSession agent mergeConversationsFrom: aDescriptorOnDisk base: descriptor
]

{ #category : 'writing' }
GtLWorkSessionDescriptorFile >> movedTo: aDirectory [
	"The folder Create made the file in was renamed to aDirectory."

	descriptor ifNotNil: [ descriptor directory: aDirectory ].
	stamp := self class stampIn: aDirectory
]

{ #category : 'reading' }
GtLWorkSessionDescriptorFile >> onDisk [
	"The descriptor as session.json says it now, or nil when there is none. One that does not read is never written over: its error says why."

	| aFile |
	aFile := workSession fileNamed: GtLWorkSessionDescriptor fileName.
	aFile exists ifFalse: [ ^ nil ].
	^ [ GtLWorkSessionDescriptor readFromDirectory: workSession directory ]
		on: Error
		do: [ :anError | 
			self
				error: GtLWorkSessionDescriptor fileName
						, ' does not read, so it is not written over: '
						, (anError messageText ifEmpty: [ anError description ]) ]
]

{ #category : 'printing' }
GtLWorkSessionDescriptorFile >> printOn: aStream [
	super printOn: aStream.
	aStream
		nextPutAll: ' of ';
		print: workSession name
]

{ #category : 'initialization' }
GtLWorkSessionDescriptorFile >> setWorkSession: aWorkSession [
	workSession := aWorkSession
]

{ #category : 'accessing' }
GtLWorkSessionDescriptorFile >> stamp [
	^ stamp
]

{ #category : 'accessing' }
GtLWorkSessionDescriptorFile >> stamp: aStamp [
	"The stamp of the file the catalog read the descriptor from; nil makes every scan read it again."

	stamp := aStamp
]

{ #category : 'writing' }
GtLWorkSessionDescriptorFile >> write [
	"Never over a session.json of a newer format, nor over one that does not read: both are another writer's, and stay as they are. Answers the descriptor written, or my base when the write is skipped: outside a step without the lease (GtLWorkSession>>#failStepWithoutTheLease), once the folder went to the trash, or over a file that does not read."

	| aDescriptorOnDisk |
	self mayWrite
		ifFalse: [ workSession failStepWithoutTheLease.
			^ descriptor ].
	self isReadOnly
		ifTrue: [ ^ self error: 'the descriptor has a newer format: read-only' ].
	aDescriptorOnDisk := self onDisk.
	aDescriptorOnDisk ifNotNil: [ self mergeFrom: aDescriptorOnDisk ].
	descriptor := workSession asDescriptor.
	descriptor writeOver: aDescriptorOnDisk.
	stamp := self class stampIn: workSession directory.
	workSession problems descriptorWriteProblem: nil.
	^ descriptor
]

{ #category : 'writing' }
GtLWorkSessionDescriptorFile >> writeUnlessReadOnly [
	"What the monitor observes outside an operation (an agent event, a captured id, an adopted image, a turn end it moved) is persisted unless session.json is read-only: a file of a newer format is another writer's, so the observation stays in this image's memory. An operation's step writes through write, which refuses such a file. Called under the work session's mutex. Answers the descriptor written, or nil when skipped."

	self isReadOnly ifTrue: [ ^ nil ].
	^ self write
]
