"
I am what an agent image knows about its own work session: its title, id, folders, bound ports, agent and startup state.

I read it all from the image's {{gtClass:GtLAgentImageStartup}}: its descriptor and the status the image wrote. {{gtClass:GtLWorldMarking}} shows me in the dropdown of the work session button in the toolbar of the image's worlds, with the actions that make sense inside the agent image: my methods marked {{gtPragma:gtAgentImageAction}} ({{gtMethod:GtLAgentImageInfo>>#imageActions}}), which open the session folder or the agent folder, copy the id, or inspect me or the startup in a window of their own.
"
Class {
	#name : 'GtLAgentImageInfo',
	#superclass : 'Object',
	#instVars : [
		'agentImageStartup'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLAgentImageInfo class >> agentImageStartup: anAgentImageStartup [
	^ self new setAgentImageStartup: anAgentImageStartup
]

{ #category : 'accessing' }
GtLAgentImageInfo >> agentFolder [
	^ self descriptor spec agentFolder ifNotNil: [ :aPath | aPath asFileReference ]
]

{ #category : 'accessing' }
GtLAgentImageInfo >> agentImageStartup [
	^ agentImageStartup
]

{ #category : 'accessing' }
GtLAgentImageInfo >> agentText [
	| aKind |
	aKind := self descriptor spec agentKind ifNil: [ ^ 'none' ].
	^ self agentFolder
		ifNil: [ aKind asString ]
		ifNotNil: [ :aFolder | aKind asString , ' in ' , aFolder fullName ]
]

{ #category : 'accessing' }
GtLAgentImageInfo >> currentDescriptor [
	"The descriptor as the session folder has it now: the workbench writes a rename or another appearance there before it marks the worlds again. The startup's when the file cannot be read."

	^ [ GtLWorkSessionDescriptor readFromDirectory: self directory ]
		on: Error
		do: [ :anError | self descriptor ]
]

{ #category : 'accessing' }
GtLAgentImageInfo >> descriptor [
	^ agentImageStartup descriptor
]

{ #category : 'accessing' }
GtLAgentImageInfo >> directory [
	^ agentImageStartup sessionDirectory
]

{ #category : 'actions' }
GtLAgentImageInfo >> gtCopyIdActionFor: anAction [
	<gtAgentImageAction>
	^ anAction button
		label: 'Copy id';
		icon: BrGlamorousVectorIcons clipboard;
		id: #'agent-image-copy-id';
		priority: 2;
		action: [ :aButton | Clipboard clipboardText: self sessionId ]
]

{ #category : 'views' }
GtLAgentImageInfo >> gtInfoFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Session';
		priority: 10;
		question: 'Which work session is this image, where does it live and what does it run?';
		items: [ self rows ];
		column: 'Name'
			text: [ :each | each key ]
			width: 100;
		column: 'Value' text: [ :each | each value ];
		send: [ :each | each value ]
]

{ #category : 'actions' }
GtLAgentImageInfo >> gtInspectInfoActionFor: anAction [
	<gtAgentImageAction>
	^ anAction button
		label: 'Inspect';
		icon: BrGlamorousVectorIcons inspect;
		id: #'agent-image-inspect-info';
		priority: 5;
		action: [ :aButton | self open: self from: aButton ]
]

{ #category : 'actions' }
GtLAgentImageInfo >> gtInspectServicesActionFor: anAction [
	<gtAgentImageAction>
	^ anAction button
		label: 'Services and startup';
		icon: BrGlamorousVectorIcons inspect;
		id: #'agent-image-inspect-startup';
		priority: 4;
		action: [ :aButton | self open: agentImageStartup from: aButton ]
]

{ #category : 'actions' }
GtLAgentImageInfo >> gtOpenAgentFolderActionFor: anAction [
	<gtAgentImageAction>
	self agentFolder ifNil: [ ^ anAction noAction ].
	^ anAction button
		label: 'Agent folder';
		icon: BrGlamorousVectorIcons folder;
		id: #'agent-image-open-agent-folder';
		priority: 3;
		action: [ :aButton | self open: self agentFolder from: aButton ]
]

{ #category : 'actions' }
GtLAgentImageInfo >> gtOpenSessionFolderActionFor: anAction [
	<gtAgentImageAction>
	^ anAction button
		label: 'Session folder';
		icon: BrGlamorousVectorIcons folder;
		id: #'agent-image-open-folder';
		priority: 1;
		action: [ :aButton | self open: self directory from: aButton ]
]

{ #category : 'actions' }
GtLAgentImageInfo >> imageActions [
	^ GtPhlowActionsCollector new
		pragmaName: #gtAgentImageAction;
		fromObject: self;
		collect
]

{ #category : 'actions' }
GtLAgentImageInfo >> open: anObject from: anElement [
	"The dropdown of a world's work session button has no pager to spawn into: the object opens in its own window."

	BlSpace new
		withCommonSettings;
		objectInPager: anObject;
		showFrom: anElement
]

{ #category : 'accessing' }
GtLAgentImageInfo >> portsText [
	| thePorts |
	thePorts := agentImageStartup status boundPorts associations
			sorted: [ :a :b | a value <= b value ].
	thePorts ifEmpty: [ ^ 'none bound yet' ].
	^ ', '
		join: (thePorts collect: [ :each | each key , ' ' , each value printString ])
]

{ #category : 'printing' }
GtLAgentImageInfo >> printOn: aStream [
	aStream
		nextPutAll: 'Agent image of ';
		nextPutAll: self sessionId
]

{ #category : 'accessing' }
GtLAgentImageInfo >> rows [
	^ self rowsWithTitle: self title
]

{ #category : 'accessing' }
GtLAgentImageInfo >> rowsWithTitle: aTitle [
	^ {'Title' -> aTitle.
		'Id' -> self sessionId.
		'Folder' -> self directory fullName.
		'Ports' -> self portsText.
		'Workbench' -> self workbenchDirectory fullName.
		'Agent' -> self agentText.
		'State' -> self stateText.
		'Workbench image link' -> self workbenchImageLinkText}
]

{ #category : 'accessing' }
GtLAgentImageInfo >> sessionId [
	^ self descriptor name
]

{ #category : 'initialization' }
GtLAgentImageInfo >> setAgentImageStartup: anAgentImageStartup [
	agentImageStartup := anAgentImageStartup
]

{ #category : 'accessing' }
GtLAgentImageInfo >> stateText [
	^ agentImageStartup status state asString
]

{ #category : 'accessing' }
GtLAgentImageInfo >> title [
	^ self descriptor title ifNil: [ self sessionId ]
]

{ #category : 'accessing' }
GtLAgentImageInfo >> windowTitleFor: aTitle [
	^ aTitle = self sessionId
		ifTrue: [ 'GT — ' , aTitle ]
		ifFalse: [ 'GT — ' , aTitle , ' · ' , self sessionId ]
]

{ #category : 'accessing' }
GtLAgentImageInfo >> workbenchDirectory [
	"A session folder is <workbench>/sessions/<id>."

	^ self directory parent parent
]

{ #category : 'accessing' }
GtLAgentImageInfo >> workbenchImageLinkText [
	^ 'none: the workbench image drives this image through its control channel; this image has no link back'
]
