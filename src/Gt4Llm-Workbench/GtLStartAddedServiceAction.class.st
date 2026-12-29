"
I am the step of Start MCP server that asks the running agent image to start a service just added to its spec, and keeps the port it bound.

I evaluate through the image's control channel, as {{gtClass:GtLEvaluateInImageAction}} does, a source that starts the service as a run caused by my step ({{gtMethod:GtLAgentImageStartup>>#startAddedServiceNamed:causedBy:}}), so the image starts it once and a retry of my step gets the earlier answer. The work session records the bound port in its descriptor; my output boundPorts names it. My check is satisfied when the service is bound already. I am the commit point of Start MCP server: from here the service runs. {{gtClass:GtLStartMcpServerPlanner}} adds me.
"
Class {
	#name : 'GtLStartAddedServiceAction',
	#superclass : 'GtLEvaluateInImageAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLStartAddedServiceAction class >> jsonType [
	^ 'session.startAddedService'
]

{ #category : 'declaring' }
GtLStartAddedServiceAction class >> outputs [
	^ #('value' 'boundPorts')
]

{ #category : 'declaring' }
GtLStartAddedServiceAction class >> parameters [
	^ super parameters , {GtLActionParameter named: #service kind: #string}
]

{ #category : 'instance creation' }
GtLStartAddedServiceAction class >> service: aName [
	^ self
		with: (Dictionary new
				at: 'label' put: 'Start it in the image';
				at: 'service' put: aName;
				yourself)
]

{ #category : 'checking' }
GtLStartAddedServiceAction >> checkIn: aContext [
	| aService |
	aService := (self workSessionIn: aContext) services
			detect: [ :each | each name = (self at: #service) ]
			ifNone: [ ^ GtLCheckResult
					impossible: 'the work session has no service ' , (self at: #service) ].
	aService boundPort
		ifNotNil: [ :aPort | 
			^ GtLCheckResult
				satisfied: (self at: #service) , ' is bound on ' , aPort printString , ' already' ].
	^ super checkIn: aContext
]

{ #category : 'accessing' }
GtLStartAddedServiceAction >> intent [
	^ 'the running agent image starts the service and answers the port it bound, which the descriptor records'
]

{ #category : 'running' }
GtLStartAddedServiceAction >> performIn: aContext [
	| aName aPort |
	aName := self at: #service.
	aPort := [ (self controllerIn: aContext)
			evaluate: (self sourceIn: aContext)
			in: aContext ]
			on: Error
			do: [ :anError | self error: aName , ' did not start: ' , anError messageText ].
	(self workSessionIn: aContext) noteService: aName boundOn: aPort.
	aContext output: 'value' put: aPort.
	aContext
		output: 'boundPorts'
		put: (Dictionary new
				at: aName put: aPort;
				yourself).
	aContext message: aName , ' bound on ' , aPort printString
]

{ #category : 'running' }
GtLStartAddedServiceAction >> sourceIn: aContext [
	"The agent image starts the service as a single-step run caused by my step (GtLAgentImageStartup>>#startAddedServiceNamed:causedBy:)."

	^ GtLAgentImageStartup
		startAddedServiceNamedSource: (self at: #service)
		causedBy: (self causeIn: aContext)
]
