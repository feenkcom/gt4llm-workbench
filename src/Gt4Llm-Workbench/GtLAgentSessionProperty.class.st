"
I am one row of an agent session's properties: a label, the value now and, when it differs, the value the next run gets.

I also say how the property can change (live, at the next run or conversation, or never) and hold the object a click opens: the settings, the setup, an option of the live ACP session or the MCP servers. {{gtClass:GtLAgentSessionProperties}} makes me and lists me in its Properties view; the work session's header shows me.
"
Class {
	#name : 'GtLAgentSessionProperty',
	#superclass : 'Object',
	#instVars : [
		'key',
		'label',
		'value',
		'nextValue',
		'changes',
		'object',
		'changesReason'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentSessionProperty class >> key: aSymbol label: aLabel value: aValueText nextValue: aNextValueTextOrNil [
	^ self new
		setKey: aSymbol
		label: aLabel
		value: aValueText
		nextValue: aNextValueTextOrNil
]

{ #category : 'accessing' }
GtLAgentSessionProperty >> changes [
	"How the property can change: live, at the next run or conversation, or never."

	^ changes ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLAgentSessionProperty >> changes: aString [
	changes := aString
]

{ #category : 'accessing' }
GtLAgentSessionProperty >> changesReason [
	"Why the value changes as changes says, shown as its tooltip; nil when changes says it all."

	^ changesReason
]

{ #category : 'accessing' }
GtLAgentSessionProperty >> changesReason: aStringOrNil [
	changesReason := aStringOrNil
]

{ #category : 'testing' }
GtLAgentSessionProperty >> hasPendingChange [
	^ nextValue notNil and: [ nextValue ~= value ]
]

{ #category : 'accessing' }
GtLAgentSessionProperty >> key [
	^ key
]

{ #category : 'accessing' }
GtLAgentSessionProperty >> label [
	^ label
]

{ #category : 'accessing' }
GtLAgentSessionProperty >> nextValue [
	"What the next run gets, when it is known apart from the value now."

	^ nextValue
]

{ #category : 'accessing' }
GtLAgentSessionProperty >> object [
	^ object
]

{ #category : 'accessing' }
GtLAgentSessionProperty >> object: anObject [
	object := anObject
]

{ #category : 'printing' }
GtLAgentSessionProperty >> printOn: aStream [
	aStream
		nextPutAll: label;
		nextPutAll: ': ';
		nextPutAll: self valueText
]

{ #category : 'initialization' }
GtLAgentSessionProperty >> setKey: aSymbol label: aLabel value: aValueText nextValue: aNextValueTextOrNil [
	key := aSymbol.
	label := aLabel.
	value := aValueText.
	nextValue := aNextValueTextOrNil
]

{ #category : 'accessing' }
GtLAgentSessionProperty >> value [
	^ value
]

{ #category : 'printing' }
GtLAgentSessionProperty >> valueText [
	^ self hasPendingChange
		ifTrue: [ value , ' (next run: ' , nextValue , ')' ]
		ifFalse: [ value ]
]
