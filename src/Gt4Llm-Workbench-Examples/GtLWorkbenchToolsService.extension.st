Extension { #name : 'GtLWorkbenchToolsService' }

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchToolsService >> server: aMcpServer [
	"A seam for examples, which must not open a port."

	server := aMcpServer.
	workbench addWorkbenchToolsTo: server
]
