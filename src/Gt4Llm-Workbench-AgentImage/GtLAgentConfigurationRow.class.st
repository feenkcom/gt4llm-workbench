"
I am one row of an agent configuration plan: a file or a settings key of the agent folder, what the plan does with it, and why.

My decision is #write, #unchanged, #share, #keep, #replace or #remove; only write, replace and remove change the folder ({{gtMethod:GtLAgentConfigurationRow>>#changesTheFolder}}). A row with a key is about a key of a settings file, one without about a whole file ({{gtMethod:GtLAgentConfigurationRow>>#isFileRow}}). I am plain data: the agent image answers my dictionary through the control channel ({{gtMethod:GtLAgentConfigurationRow>>#asDictionary}}), and the workbench image reads it back ({{gtMethod:GtLAgentConfigurationRow class>>#fromDictionary:}}) and shows it with the columns of the plan's own view ({{gtMethod:GtLAgentConfigurationRow class>>#listIn:title:question:rows:}}).
"
Class {
	#name : 'GtLAgentConfigurationRow',
	#superclass : 'Object',
	#instVars : [
		'path',
		'keyText',
		'decision',
		'reason',
		'contribution'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentConfigurationRow class >> fromDictionary: aDictionary [
	"A row as the agent image answered it through the control channel; a key it does not know is ignored."

	^ self
		path: (aDictionary at: 'path' ifAbsent: [ '?' ])
		key: (aDictionary at: 'key' ifAbsent: [ nil ])
		decision: (aDictionary at: 'decision' ifAbsent: [ 'keep' ]) asSymbol
		reason: (aDictionary at: 'reason' ifAbsent: [ '' ])
]

{ #category : 'views' }
GtLAgentConfigurationRow class >> listIn: aView title: aTitle question: aQuestion rows: aBlock [
	"The columns of the rows of a plan, in its own view and in Refresh configuration's view of the agent image's dry run."

	^ aView columnedList
		title: aTitle;
		priority: 10;
		question: aQuestion;
		items: aBlock;
		column: 'File'
			text: [ :each | each path ]
			width: 220;
		column: 'Key'
			text: [ :each | each keyText ifNil: [ '' ] ]
			width: 200;
		column: 'Decision'
			text: [ :each | each decision ]
			width: 80;
		column: 'Why' text: [ :each | each reason ]
]

{ #category : 'instance creation' }
GtLAgentConfigurationRow class >> path: aRelativePath key: aKeyTextOrNil decision: aSymbol reason: aString [
	^ self new
		setPath: aRelativePath
		key: aKeyTextOrNil
		decision: aSymbol
		reason: aString
]

{ #category : 'converting' }
GtLAgentConfigurationRow >> asDictionary [
	^ OrderedDictionary new
		at: 'path' put: path;
		at: 'key' put: keyText;
		at: 'decision' put: decision;
		at: 'reason' put: reason;
		yourself
]

{ #category : 'testing' }
GtLAgentConfigurationRow >> changesTheFolder [
	^ #(#write #replace #remove) includes: decision
]

{ #category : 'accessing' }
GtLAgentConfigurationRow >> contribution [
	^ contribution
]

{ #category : 'accessing' }
GtLAgentConfigurationRow >> contribution: aContribution [
	contribution := aContribution
]

{ #category : 'accessing' }
GtLAgentConfigurationRow >> decision [
	^ decision
]

{ #category : 'testing' }
GtLAgentConfigurationRow >> isFileRow [
	^ keyText isNil
]

{ #category : 'accessing' }
GtLAgentConfigurationRow >> keyText [
	^ keyText
]

{ #category : 'accessing' }
GtLAgentConfigurationRow >> path [
	^ path
]

{ #category : 'printing' }
GtLAgentConfigurationRow >> printOn: aStream [
	aStream nextPutAll: self text
]

{ #category : 'accessing' }
GtLAgentConfigurationRow >> reason [
	^ reason
]

{ #category : 'initialization' }
GtLAgentConfigurationRow >> setPath: aRelativePath key: aKeyTextOrNil decision: aSymbol reason: aString [
	path := aRelativePath.
	keyText := aKeyTextOrNil.
	decision := aSymbol.
	reason := aString
]

{ #category : 'accessing' }
GtLAgentConfigurationRow >> text [
	^ decision , ' ' , path , (keyText ifNil: [ '' ] ifNotNil: [ ' ' , keyText ])
		, (reason ifEmpty: [ '' ] ifNotEmpty: [ ': ' , reason ])
]
