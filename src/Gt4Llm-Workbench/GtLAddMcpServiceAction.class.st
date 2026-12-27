"
I am the step of Start MCP server that adds a new MCP service to a work session's spec and writes its descriptor.

The service, named by my parameter service, gets a free port and a startup step that starts it at every start of the image ({{gtMethod:GtLWorkSession>>#addMcpServiceNamed:}}). My check is satisfied when the spec has the service already; my undo removes it again ({{gtClass:GtLRemoveMcpServiceAction}}). {{gtClass:GtLStartMcpServerPlanner}} adds me.
"
Class {
	#name : 'GtLAddMcpServiceAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLAddMcpServiceAction class >> hostIntent [
	^ #replaceFile
]

{ #category : 'declaring' }
GtLAddMcpServiceAction class >> jsonType [
	^ 'session.addMcpService'
]

{ #category : 'declaring' }
GtLAddMcpServiceAction class >> parameters [
	^ {GtLParameter named: #service kind: #string}
]

{ #category : 'instance creation' }
GtLAddMcpServiceAction class >> service: aName [
	^ self
		with: (Dictionary new
				at: 'service' put: aName;
				yourself)
]

{ #category : 'running' }
GtLAddMcpServiceAction >> checkIn: aStep [
	((self workSessionIn: aStep) spec serviceNamed: (self at: #service))
		ifNotNil: [ ^ GtLCheck
				satisfied: 'the work session has the service ' , (self at: #service) , ' already' ].
	^ GtLCheck needed: 'the work session has no service ' , (self at: #service)
]

{ #category : 'running' }
GtLAddMcpServiceAction >> compensationIn: aStep [
	^ GtLRemoveMcpServiceAction service: (self at: #service)
]

{ #category : 'accessing' }
GtLAddMcpServiceAction >> intent [
	^ 'adds the MCP service ' , (self at: #service)
		, ' with a free port to the work session, and the startup step that starts it at every start'
]

{ #category : 'accessing' }
GtLAddMcpServiceAction >> label [
	^ 'Add an MCP service'
]

{ #category : 'running' }
GtLAddMcpServiceAction >> performIn: aStep [
	aStep
		message: ((self workSessionIn: aStep) addMcpServiceNamed: (self at: #service))
				printString
]
