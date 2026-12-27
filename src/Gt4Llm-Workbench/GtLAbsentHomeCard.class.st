"
I am a card of GT's Start section that is not shown, used while the workbench is not enabled.

{{gtMethod:GtHomeMultiCardGetStartedSection>>#gtLWorkbenchCard}} answers me instead of the Work sessions card when the workbench is not offered; the section drops a card that answers true to isEmpty, so nothing appears. I answer an empty frame when asked to build my element, so showing me anywhere is harmless. GT's GtEmptyHomeCard is not used: it is deprecated, since its element is the card itself and showing it loops.
"
Class {
	#name : 'GtLAbsentHomeCard',
	#superclass : 'GtHomeCard',
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'accessing' }
GtLAbsentHomeCard >> create [
	^ BrFrame new
]

{ #category : 'testing' }
GtLAbsentHomeCard >> isEmpty [
	^ true
]
