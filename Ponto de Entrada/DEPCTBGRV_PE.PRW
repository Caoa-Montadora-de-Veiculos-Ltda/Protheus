#include "Protheus.ch"

// P.E. depois da contabilizacao 
User Function DEPCTBGRV()
Local aArea	        := GetArea()
local nOpc          := PARAMIXB[1]
Local _cGrpMot      := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec      := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

    //If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
    If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474      
        U_CMVSAP09(nOpc)
    //ElseIf ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Franco da Rocha | Caoa
    ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
        U_ZSAPF009(nOpc)        //Criar SZ7 Integra SAP
    EndIf
   RestArea(aArea)

Return()		
