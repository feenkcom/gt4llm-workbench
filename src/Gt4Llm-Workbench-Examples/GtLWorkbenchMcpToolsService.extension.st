Extension { #name : 'GtLWorkbenchMcpToolsService' }

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchMcpToolsService >> server: aMcpServer [
	"A seam for examples, which must not open a port."

	server := aMcpServer.
	workbench addWorkbenchMcpToolsTo: server
]
