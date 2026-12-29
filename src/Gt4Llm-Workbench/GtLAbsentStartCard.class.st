"
I am an invisible card of GT's Start section: {{gtMethod:GtHomeMultiCardGetStartedSection>>#gtLWorkbenchCard}} answers me instead of the Work sessions card while the image does not offer the workbench (not enabled, or enabled for the next start only: {{gtMethod:GtLWorkbenchEnablement>>#offersTheWorkbench}}).

The section drops a card that answers true to isEmpty, so nothing appears, and my element is an empty frame, so showing me anywhere is harmless. GT's GtEmptyHomeCard is not used: its element is the card itself, and showing it loops.
"
Class {
	#name : 'GtLAbsentStartCard',
	#superclass : 'GtHomeCard',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLAbsentStartCard >> create [
	^ BrFrame new
]

{ #category : 'testing' }
GtLAbsentStartCard >> isEmpty [
	^ true
]
