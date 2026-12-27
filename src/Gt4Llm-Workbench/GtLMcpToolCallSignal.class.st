"
I am the start or the end of one call of a workbench tool through MCP in the workbench's Beacon log: the tool's name and the requester, and at the end how long it took and how it ended.

{{gtMethod:GtLWorkbenchTool>>#signalCall:during:}} emits me around the call, while the workbench has a Beacon observer.
"
Class {
	#name : 'GtLMcpToolCallSignal',
	#superclass : 'GtLSignal',
	#category : 'Gt4Llm-Workbench-Beacon',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Beacon'
}
