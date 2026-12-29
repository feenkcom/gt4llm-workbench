"
I am the error of a change asked of a read-only host.

Code that may only read, such as the facts gathered for a plan, a check, a preview or the decision of an undo, works on a read-only copy of the host ({{gtMethod:GtLHost>>#asReadOnly}}). A change it asks of that host or of its services reaches the host's gate ({{gtMethod:GtLHost>>#change:do:}}) and signals me, so a side effect while planning is found at once instead of changing the disk. A write through {{gtClass:GtLAtomicFile}}, {{gtClass:GtLLockFile}} or {{gtClass:GtLCanonicalJson}} works below the gate and is not caught: code that may only read never uses them.
"
Class {
	#name : 'GtLReadOnlyHostRefusal',
	#superclass : 'Error',
	#category : 'Gt4Llm-Host-Host',
	#package : 'Gt4Llm-Host',
	#tag : 'Host'
}
