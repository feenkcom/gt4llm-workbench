"
I am the setting of the MCP port range of the work sessions, which refuses a range that leaves no port for them.

The workbench MCP tools are served on the last port of this range unless the setting workbenchMcpToolsPort names another ({{gtMethod:GtLWorkbenchSettings>>#workbenchMcpToolsPortOrDefault}}), and no work session is given that port; so a range of one port that is the workbench MCP tools' port is refused, with the remedy: two ports at least, or the workbench MCP tools' port outside the range.
"
Class {
	#name : 'GtLMcpPortRangeSetting',
	#superclass : 'GtLWorkbenchSetting',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'private' }
GtLMcpPortRangeSetting >> valueFrom: aString in: aSettings [
	"The work sessions take the ports of the range other than the workbench MCP tools' port."

	| aRange aToolsPort |
	aRange := self valueFrom: aString.
	aToolsPort := aSettings workbenchMcpToolsPort ifNil: [ aRange last ].
	(aRange first = aRange last and: [ aRange first = aToolsPort ])
		ifTrue: [ self
				error: (type textOf: aRange)
						, ' leaves no port for the work sessions: its only port is the workbench MCP tools'' port; give the range two ports at least, or set the workbench MCP tools'' port outside it' ].
	^ aRange
]
