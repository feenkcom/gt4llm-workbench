"
I am one bar of a timeline lane: a span of time, a label for the tooltip, a kind that picks the colour (conversation, run, turn, tool, failed tool, sub-agent) and the object a click opens. A bar without an end lasts until the timeline's end (it is still running).
"
Class {
	#name : 'GtLTimelineBar',
	#superclass : 'Object',
	#instVars : [
		'label',
		'start',
		'end',
		'object',
		'kind'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLTimelineBar class >> kindNames [
	^ OrderedDictionary new
		at: #conversation put: 'conversation';
		at: #run put: 'run';
		at: #turn put: 'turn';
		at: #tool put: 'tool call';
		at: #failedTool put: 'failed tool call';
		at: #subagent put: 'sub-agent';
		yourself
]

{ #category : 'instance creation' }
GtLTimelineBar class >> label: aString start: aStart end: anEndOrNil object: anObject kind: aSymbol [
	^ self new
		setLabel: aString
		start: aStart
		end: anEndOrNil
		object: anObject
		kind: aSymbol
]

{ #category : 'accessing' }
GtLTimelineBar >> color [
	^ {#conversation -> (Color blue alpha: 0.18).
		#run -> (Color green darker alpha: 0.45).
		#turn -> (Color gray alpha: 0.3).
		#tool -> (Color blue alpha: 0.7).
		#failedTool -> (Color red alpha: 0.8).
		#subagent -> (Color purple alpha: 0.6)} asDictionary
		at: kind
		ifAbsent: [ Color gray ]
]

{ #category : 'accessing' }
GtLTimelineBar >> end [
	^ end
]

{ #category : 'accessing' }
GtLTimelineBar >> endIn: aTimeline [
	^ end ifNil: [ aTimeline end ]
]

{ #category : 'accessing' }
GtLTimelineBar >> kind [
	^ kind
]

{ #category : 'accessing' }
GtLTimelineBar >> label [
	^ label
]

{ #category : 'accessing' }
GtLTimelineBar >> object [
	^ object
]

{ #category : 'printing' }
GtLTimelineBar >> printOn: aStream [
	aStream
		nextPutAll: label;
		nextPutAll: ' · ';
		nextPutAll: (end
				ifNil: [ 'still running' ]
				ifNotNil: [ (end - start) totalSeconds rounded printString , ' s' ])
]

{ #category : 'initialization' }
GtLTimelineBar >> setLabel: aString start: aStart end: anEndOrNil object: anObject kind: aSymbol [
	label := aString.
	start := aStart.
	end := anEndOrNil.
	object := anObject.
	kind := aSymbol
]

{ #category : 'accessing' }
GtLTimelineBar >> start [
	^ start
]
