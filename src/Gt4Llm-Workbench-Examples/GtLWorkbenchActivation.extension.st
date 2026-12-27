Extension { #name : 'GtLWorkbenchActivation' }

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchActivation >> pretendMadeInAnEarlierSession [
	vmSession := Object new
]

{ #category : '*Gt4Llm-Workbench-Examples' }
GtLWorkbenchActivation class >> useEnablement: anEnablement during: aBlock [
	"The entry points that GT and the session manager call on me follow anEnablement in this process while aBlock runs: for examples, which must not enable the image's workbench."

	^ GtLWorkbenchEnablementVariable value: anEnablement during: aBlock
]
