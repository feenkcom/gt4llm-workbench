"
I make the cells of the workbench's columned views that need more than a text.

{{gtMethod:GtLViewCells class>>#labelWithTooltip:}} gives a label whose text may be cut at the pane's edge and shows all of it as a tooltip, for long reasons and outcomes in the views of a work session (Conversations, MCP servers, Menu items, Work). The views of the domain objects use me so that they build no element themselves.
"
Class {
	#name : 'GtLViewCells',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'cells' }
GtLViewCells class >> labelWithTooltip: aStringOrText [
	"A cell of a columned view whose text may be cut at the pane's edge: it gives all of its text as a tooltip."

	^ BrLabel new
		aptitude: BrGlamorousLabelAptitude new
				+ (BrGlamorousWithExplicitTooltipAptitude
						content: [ BrLabel new
								aptitude: BrGlamorousLabelAptitude new;
								padding: (BlInsets all: 5);
								text: aStringOrText ]);
		hMatchParent;
		text: aStringOrText
]
