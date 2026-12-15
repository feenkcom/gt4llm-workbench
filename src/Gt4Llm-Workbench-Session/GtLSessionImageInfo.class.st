"
I am what a session image knows about its own work session: title, id, folder, bound ports, workbench, agent and startup state, read from its startup run (the descriptor and the status the image wrote). The label on the top bar of the image's worlds shows me in a dropdown, with the actions that make sense inside the session image (my <gtSessionImageAction> methods).
"
Class {
	#name : 'GtLSessionImageInfo',
	#superclass : 'Object',
	#instVars : [
		'startupRun'
	],
	#category : 'Gt4Llm-Workbench-Session-Image',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLSessionImageInfo class >> startupRun: aStartupRun [
	^ self new setStartupRun: aStartupRun
]

{ #category : 'accessing' }
GtLSessionImageInfo >> agentFolder [
	^ self descriptor spec agentFolder ifNotNil: [ :aPath | aPath asFileReference ]
]

{ #category : 'accessing' }
GtLSessionImageInfo >> agentText [
	| aKind |
	aKind := self descriptor spec agentKind ifNil: [ ^ 'none' ].
	^ self agentFolder
		ifNil: [ aKind asString ]
		ifNotNil: [ :aFolder | aKind asString , ' in ' , aFolder fullName ]
]

{ #category : 'accessing' }
GtLSessionImageInfo >> descriptor [
	^ startupRun descriptor
]

{ #category : 'accessing' }
GtLSessionImageInfo >> directory [
	^ startupRun sessionDirectory
]

{ #category : 'actions' }
GtLSessionImageInfo >> gtCopyIdActionFor: anAction [
	<gtSessionImageAction>
	^ anAction button
		label: 'Copy id';
		icon: BrGlamorousVectorIcons clipboard;
		id: #'session-image-copy-id';
		priority: 2;
		action: [ :aButton | Clipboard clipboardText: self sessionId ]
]

{ #category : 'views' }
GtLSessionImageInfo >> gtInfoFor: aView [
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
GtLSessionImageInfo >> gtInspectInfoActionFor: anAction [
	<gtSessionImageAction>
	^ anAction button
		label: 'Inspect';
		icon: BrGlamorousVectorIcons inspect;
		id: #'session-image-inspect-info';
		priority: 5;
		action: [ :aButton | self open: self from: aButton ]
]

{ #category : 'actions' }
GtLSessionImageInfo >> gtInspectServicesActionFor: anAction [
	<gtSessionImageAction>
	^ anAction button
		label: 'Services and startup';
		icon: BrGlamorousVectorIcons inspect;
		id: #'session-image-inspect-startup';
		priority: 4;
		action: [ :aButton | self open: startupRun from: aButton ]
]

{ #category : 'actions' }
GtLSessionImageInfo >> gtOpenAgentFolderActionFor: anAction [
	<gtSessionImageAction>
	self agentFolder ifNil: [ ^ anAction noAction ].
	^ anAction button
		label: 'Agent folder';
		icon: BrGlamorousVectorIcons folder;
		id: #'session-image-open-agent-folder';
		priority: 3;
		action: [ :aButton | self open: self agentFolder from: aButton ]
]

{ #category : 'actions' }
GtLSessionImageInfo >> gtOpenSessionFolderActionFor: anAction [
	<gtSessionImageAction>
	^ anAction button
		label: 'Session folder';
		icon: BrGlamorousVectorIcons folder;
		id: #'session-image-open-folder';
		priority: 1;
		action: [ :aButton | self open: self directory from: aButton ]
]

{ #category : 'actions' }
GtLSessionImageInfo >> imageActions [
	^ GtPhlowActionsCollector new
		pragmaName: #gtSessionImageAction;
		fromObject: self;
		collect
]

{ #category : 'accessing' }
GtLSessionImageInfo >> managerLinkText [
	^ 'none: the manager drives this image through its control channel; this image has no link back'
]

{ #category : 'actions' }
GtLSessionImageInfo >> open: anObject from: anElement [
	"The top bar of a world has no pager to spawn into: the object opens in its own window."

	BlSpace new
		withCommonSettings;
		objectInPager: anObject;
		showFrom: anElement
]

{ #category : 'accessing' }
GtLSessionImageInfo >> portsText [
	| thePorts |
	thePorts := startupRun status boundPorts associations
			sorted: [ :a :b | a value <= b value ].
	thePorts ifEmpty: [ ^ 'none bound yet' ].
	^ ', '
		join: (thePorts collect: [ :each | each key , ' ' , each value printString ])
]

{ #category : 'printing' }
GtLSessionImageInfo >> printOn: aStream [
	aStream
		nextPutAll: 'Session image of ';
		nextPutAll: self sessionId
]

{ #category : 'accessing' }
GtLSessionImageInfo >> rows [
	^ {'Title' -> self title.
		'Id' -> self sessionId.
		'Folder' -> self directory fullName.
		'Ports' -> self portsText.
		'Workbench' -> self workbenchDirectory fullName.
		'Agent' -> self agentText.
		'State' -> self stateText.
		'Manager link' -> self managerLinkText}
]

{ #category : 'accessing' }
GtLSessionImageInfo >> sessionId [
	^ self descriptor name
]

{ #category : 'initialization' }
GtLSessionImageInfo >> setStartupRun: aStartupRun [
	startupRun := aStartupRun
]

{ #category : 'accessing' }
GtLSessionImageInfo >> startupRun [
	^ startupRun
]

{ #category : 'accessing' }
GtLSessionImageInfo >> stateText [
	^ startupRun status state asString
]

{ #category : 'accessing' }
GtLSessionImageInfo >> title [
	^ self descriptor title ifNil: [ self sessionId ]
]

{ #category : 'accessing' }
GtLSessionImageInfo >> windowTitleFor: aTitle [
	^ aTitle = self sessionId
		ifTrue: [ 'GT — ' , aTitle ]
		ifFalse: [ 'GT — ' , aTitle , ' · ' , self sessionId ]
]

{ #category : 'accessing' }
GtLSessionImageInfo >> workbenchDirectory [
	"A session folder is <workbench>/sessions/<id>."

	^ self directory parent parent
]
