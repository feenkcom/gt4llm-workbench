"
I am the guard of Create: I refuse when a port the request asks for is taken, before anything of the work session exists.

I change nothing. {{gtClass:GtLCreatePlanner}} adds me.
"
Class {
	#name : 'GtLCheckRequestedPortsAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'declaring' }
GtLCheckRequestedPortsAction class >> jsonType [
	^ 'session.checkRequestedPorts'
]

{ #category : 'accessing' }
GtLCheckRequestedPortsAction >> intent [
	^ 'refuses when a requested port is taken; nothing is created yet'
]

{ #category : 'accessing' }
GtLCheckRequestedPortsAction >> label [
	^ 'Check the requested ports'
]

{ #category : 'running' }
GtLCheckRequestedPortsAction >> performIn: aContext [
	| aWorkSession |
	aWorkSession := self workSessionIn: aContext.
	(aWorkSession workbench portAllocator
		probeProblemsForServicesOf: aWorkSession spec
		for: aWorkSession name)
		ifNotEmpty: [ :theProblems | self error: ('; ' join: theProblems) ].
	aContext message: 'free'
]
