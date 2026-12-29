#include "Protheus.ch"

// P.E. depois da inclusao do titulo a pagar 
User Function FA050FIN()
	Local aArea		:= GetArea()
	Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
	Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))
	Local lRetencao as Logical


	If FwIsInCallStack("fExecTit") //Inclusao de titulo via API REST AUTOWARE - 10/10/2025
		RestArea(aArea)
		Return()
	EndIf
	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
		If Findfunction("U_CMVSAP19")
			U_CMVSAP19(3)
		EndIf
	//ElseIf ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Franco da Rocha | Caoa
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
		If Findfunction("U_ZSAPF019")
			U_ZSAPF019(3)
		EndIf
	EndIf

	//Gravacao de dados adicionais na Inclusao do Contas a Receber 
    If Findfunction("U_F0120302")
        U_F0120302(.T.)
    EndIf

	//PCCRFO - 20/08/2026 - Removido (Chamado 000807)
	/*/Atualiza o status de movimento bancario dos titulos PA
	If FindFunction("U_fStatusPA") .AND. AllTrim(SE2->E2_TIPO) == "PA"
		SE2->(DbSetOrder(1)) 
        If SE2->(DbSeek(xFilial("SE2")+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA))
			U_fStatusPA(,,"FA050FIN",SE2->(Recno())) 
		Endif
	Endif/*/

	// INICIO - Chamado ID211 - Sinaliza E2_FLUXO = 'N' somente nos titulos de
	// imposto (E2_TIPO informado no parametro FS_C012112) vinculados ao
	// titulo principal (NF) que acabou de ser incluido, para baixa automatica
	// via job F0121101. Nunca altera o titulo principal.
	If FindFunction("U_F0121102")
		If Empty(SE2->E2_TITPAI) .And. Alltrim(SE2->E2_TIPO) == 'NF' .And. Alltrim(SE2->E2_FLUXO) == 'S'

			SE2->(DbSetOrder(1)) 
        	If SE2->(DbSeek(xFilial("SE2")+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA))

				lRetencao := .F.
				
				If SED->(DbSeek(xFilial("SED") + SE2->E2_NATUREZ))
					lRetencao := AllTrim(SED->ED_CALCINS)  == "S" .Or. ;
								 AllTrim(SED->ED_CALCISS)  == "S" .Or. ;
								 AllTrim(SED->ED_CALCIRF)  == "S" .Or. ;
						    	 AllTrim(SED->ED_CALCPIS)  == "S" .Or. ;
					         	 AllTrim(SED->ED_CALCCOF)  == "S" .Or. ;
					         	 AllTrim(SED->ED_CALCCSL)  == "S"
				EndIf
		
				If lRetencao
					U_F0121102()
				Endif
			EndIf
		EndIf
	EndIf
	// FIM ID211
	RestArea(aArea)

Return()
