"
I am the undo of {{gtClass:GtLAddMcpServiceAction}}: I remove an MCP service and its startup step from a work session's spec, and write its descriptor.

My check is satisfied when the spec has no service of my name.
"
Class {
	#name : 'GtLRemoveMcpServiceAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLRemoveMcpServiceAction class >> hostIntent [
	^ #replaceFile
]

{ #category : 'declaring' }
GtLRemoveMcpServiceAction class >> jsonType [
	^ 'session.removeMcpService'
]

{ #category : 'declaring' }
GtLRemoveMcpServiceAction class >> parameters [
	^ {GtLParameter named: #service kind: #string}
]

{ #category : 'instance creation' }
GtLRemoveMcpServiceAction class >> service: aName [
	^ self
		with: (Dictionary new
				at: 'service' put: aName;
				yourself)
]

{ #category : 'running' }
GtLRemoveMcpServiceAction >> checkIn: aStep [
	((self workSessionIn: aStep) spec serviceNamed: (self at: #service))
		ifNil: [ ^ GtLCheck satisfied: 'the work session has no service ' , (self at: #service) ].
	^ GtLCheck needed: 'the work session has the service ' , (self at: #service)
]

{ #category : 'accessing' }
GtLRemoveMcpServiceAction >> intent [
	^ 'removes the MCP service ' , (self at: #service)
		, ' and its startup step from the work session'
]

{ #category : 'accessing' }
GtLRemoveMcpServiceAction >> label [
	^ 'Remove the MCP service ' , (self at: #service)
]

{ #category : 'running' }
GtLRemoveMcpServiceAction >> performIn: aStep [
	(self workSessionIn: aStep) removeMcpServiceNamed: (self at: #service).
	aStep message: 'removed ' , (self at: #service)
]
