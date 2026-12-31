Extension { #name : 'GtWorldElement' }

{ #category : '*Gt4Llm-Workbench-AgentImage' }
GtWorldElement >> gtLWorkSessionButtonActionFor: anAction [
	"The work session button, last in the toolbar of a world the agent image marked (GtLWorldMarking>>#showButtonIn:); nothing in any other world."

	<gtWorldAction>
	^ (self userData at: GtLWorldMarking worldElementKey ifAbsent: [ nil ])
		ifNil: [ anAction noAction ]
		ifNotNil: [ :aMarking | 
			anAction explicit
				priority: 60;
				stencil: [ aMarking newWorkSessionButton ] ]
]
