"
I am the start or the end of one call of a workbench MCP tool in the workbench's Beacon log: the tool's name and the requester, and at the end how long it took and how it ended.

{{gtMethod:GtLWorkbenchMcpTool>>#signalCall:during:}} emits me around the call, while the workbench has a Beacon emitter.
"
Class {
	#name : 'GtLMcpToolCallSignal',
	#superclass : 'GtLBeaconSignal',
	#category : 'Gt4Llm-Workbench-Beacon',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Beacon'
}
