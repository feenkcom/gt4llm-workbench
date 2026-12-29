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
	^ {GtLActionParameter named: #service kind: #string}
]

{ #category : 'instance creation' }
GtLRemoveMcpServiceAction class >> service: aName [
	^ self
		with: (Dictionary new
				at: 'service' put: aName;
				yourself)
]

{ #category : 'running' }
GtLRemoveMcpServiceAction >> checkIn: aContext [
	((self workSessionIn: aContext) spec serviceNamed: (self at: #service))
		ifNil: [ ^ GtLCheckResult
				satisfied: 'the work session has no service ' , (self at: #service) ].
	^ GtLCheckResult
		needed: 'the work session has the service ' , (self at: #service)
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
GtLRemoveMcpServiceAction >> performIn: aContext [
	(self workSessionIn: aContext) removeMcpServiceNamed: (self at: #service).
	aContext message: 'removed ' , (self at: #service)
]
