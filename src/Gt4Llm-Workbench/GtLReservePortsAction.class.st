"
I am the step of a start that reserves the ports of a work session's services before its image starts.

The recorded ports that no live work session took are kept, new ones come from the range of each service's kind, and the port plan the image falls back to when it cannot bind is written into the descriptor ({{gtMethod:GtLWorkSession>>#reservePorts:}}). {{gtClass:GtLStartImagePlanner}} adds me after its guard.
"
Class {
	#name : 'GtLReservePortsAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLReservePortsAction class >> jsonType [
	^ 'session.reservePorts'
]

{ #category : 'accessing' }
GtLReservePortsAction >> intent [
	^ 'keeps the recorded ports no live work session took, takes new ones from the range of each service''s kind, and writes the port plan for the image''s bind fallback'
]

{ #category : 'accessing' }
GtLReservePortsAction >> label [
	^ 'Reserve ports'
]

{ #category : 'running' }
GtLReservePortsAction >> performIn: aContext [
	^ (self workSessionIn: aContext) reservePorts: aContext
]
