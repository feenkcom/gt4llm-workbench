"
I build the steps that change a work session's services: Reallocate ports takes new free ports and writes them to the descriptor, and Start MCP server adds an MCP service with a free port and starts it in the running image.
"
Class {
	#name : 'GtLServiceChangeStepBuilder',
	#superclass : 'GtLOperationStepBuilder',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'building' }
GtLServiceChangeStepBuilder >> addReallocatePortsStepsTo: anOperation [
	(anOperation
		addStep: 'Reallocate ports'
		do: [ :aStep | 
			workSession workbench portAllocator
				reallocateServicesOf: workSession spec
				for: workSession name.
			workSession writeDescriptor.
			aStep message: workSession portsText ])
		intent: 'takes new free ports for the services and writes them to the descriptor'
]

{ #category : 'building' }
GtLServiceChangeStepBuilder >> addStartMcpServerStepsTo: anOperation [
	| aService |
	(anOperation
		addStep: 'Check the image''s code'
		do: [ :aStep | 
			workSession runsOlderWorkbenchCode
				ifTrue: [ self
						error: 'the image runs older workbench code, which cannot read the service from session.json: restart it first' ].
			aStep message: 'the image reads this descriptor' ])
		intent: 'checks that the running image can read the descriptor this manager writes'.
	(anOperation
		addStep: 'Add an MCP service'
		do: [ :aStep | 
			aService := workSession addMcpService.
			aStep message: aService printString ])
		intent: 'adds an MCP service with a free port to the work session'.
	(anOperation
		addStep: 'Start it in the image'
		do: [ :aStep | workSession startInImage: aService step: aStep ])
		intent: 'starts the service in the running image'
]

{ #category : 'accessing' }
GtLServiceChangeStepBuilder >> label [
	^ 'Service change'
]
