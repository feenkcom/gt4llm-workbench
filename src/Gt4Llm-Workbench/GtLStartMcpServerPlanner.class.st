"
I plan Start MCP server: the running agent image starts one more MCP server, on a free port.

My kind is {{gtMethod:GtLOperationKind class>>#startMcpServer}}. Three steps: a guard that the image reads the descriptor this workbench image writes ({{gtClass:GtLCheckImageCodeAction}}), the new MCP service added to the spec with a free port and its startup step ({{gtClass:GtLAddMcpServiceAction}}), then the image starts it and answers the port it bound ({{gtClass:GtLStartAddedServiceAction}}, the commit point). The service's name follows the count of the spec's MCP services, read as a fact, so a plan shown before another service came is stale.
"
Class {
	#name : 'GtLStartMcpServerPlanner',
	#superclass : 'GtLWorkSessionPlanner',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'planning' }
GtLStartMcpServerPlanner >> addStepsTo: aPlan for: aRequest from: aFacts [
	"The new service's name is decided now, from the MCP services the spec has (a fact, so a plan shown before another service came is stale); its port when it is added."

	| aName |
	(aPlan add: GtLCheckImageCodeAction new) role: #guard.
	aName := self nextMcpServiceNameFrom: aFacts.
	aPlan add: (GtLAddMcpServiceAction service: aName).
	(aPlan add: (GtLStartAddedServiceAction service: aName))
		beCommitPoint;
		intent: 'starts the service in the running image, which answers the port it bound; from here the service runs'.
	^ aPlan
]

{ #category : 'accessing' }
GtLStartMcpServerPlanner >> kindKey [
	^ #startMcpServer
]

{ #category : 'planning' }
GtLStartMcpServerPlanner >> nextMcpServiceNameFrom: aFacts [
	^ GtLWorkSession mcpServiceNameAfter: (aFacts at: 'mcpServiceNames') size
]
