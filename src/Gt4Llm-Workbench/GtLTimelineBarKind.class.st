"
I am the kind of a timeline bar: a conversation, a run, a turn, a tool call, a failed tool call, or a subagent.

I own what a kind means on a timeline: its key, its name in the legend, tooltips and counts, its colour, and whether its bars are drawn thin over their turn's time (tool calls are). {{gtMethod:GtLTimelineBarKind class>>#all}} gives the kinds in the order a track draws them, each later kind over the earlier ones (so a failed tool call stays visible over the tool calls). The legend lists them in the same order. Two kinds are equal when their keys are equal.
"
Class {
	#name : 'GtLTimelineBarKind',
	#superclass : 'Object',
	#instVars : [
		'key',
		'name',
		'color',
		'isThin'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'kinds' }
GtLTimelineBarKind class >> all [
	"The kinds in the order a track draws them, a later kind over an earlier one (a failed tool call stays visible over the tool calls); the legend lists them in this order."

	^ {self conversation.
		self run.
		self turn.
		self triggeredTurn.
		self tool.
		self failedTool.
		self subagent}
]

{ #category : 'kinds' }
GtLTimelineBarKind class >> conversation [
	^ self
		key: #conversation
		name: 'conversation'
		color: (Color blue alpha: 0.18)
		isThin: false
]

{ #category : 'kinds' }
GtLTimelineBarKind class >> failedTool [
	"A call that failed, or that the user rejected or interrupted."

	^ self
		key: #failedTool
		name: 'failed tool call'
		color: (Color red alpha: 0.8)
		isThin: true
]

{ #category : 'instance creation' }
GtLTimelineBarKind class >> key: aSymbol name: aString color: aColor isThin: aBoolean [
	^ self new
		setKey: aSymbol
		name: aString
		color: aColor
		isThin: aBoolean
]

{ #category : 'kinds' }
GtLTimelineBarKind class >> run [
	^ self
		key: #run
		name: 'run'
		color: (Color green darker alpha: 0.45)
		isThin: false
]

{ #category : 'kinds' }
GtLTimelineBarKind class >> subagent [
	^ self
		key: #subagent
		name: 'subagent'
		color: (Color purple alpha: 0.6)
		isThin: false
]

{ #category : 'kinds' }
GtLTimelineBarKind class >> tool [
	"Tool calls are drawn thin, over their turn's time."

	^ self
		key: #tool
		name: 'tool call'
		color: (Color blue alpha: 0.7)
		isThin: true
]

{ #category : 'kinds' }
GtLTimelineBarKind class >> triggeredTurn [
	"A turn a background task's notification started, in the turns lane: another colour than a turn the user's prompt started, as it often follows that turn at once."

	^ self
		key: #triggeredTurn
		name: 'turn a background task started'
		color: (Color orange alpha: 0.35)
		isThin: false
]

{ #category : 'kinds' }
GtLTimelineBarKind class >> turn [
	^ self
		key: #turn
		name: 'turn'
		color: (Color gray alpha: 0.3)
		isThin: false
]

{ #category : 'comparing' }
GtLTimelineBarKind >> = anObject [
	^ self class = anObject class and: [ key = anObject key ]
]

{ #category : 'accessing' }
GtLTimelineBarKind >> color [
	^ color
]

{ #category : 'comparing' }
GtLTimelineBarKind >> hash [
	^ key hash
]

{ #category : 'testing' }
GtLTimelineBarKind >> isThin [
	^ isThin
]

{ #category : 'accessing' }
GtLTimelineBarKind >> key [
	^ key
]

{ #category : 'accessing' }
GtLTimelineBarKind >> name [
	^ name
]

{ #category : 'printing' }
GtLTimelineBarKind >> printOn: aStream [
	aStream nextPutAll: name
]

{ #category : 'initialization' }
GtLTimelineBarKind >> setKey: aSymbol name: aString color: aColor isThin: aBoolean [
	key := aSymbol.
	name := aString.
	color := aColor.
	isThin := aBoolean
]
