#include "totvs.ch"
#include "protheus.ch"

/*
@history    GAP495  Solicitação Remessa inclusão do endereço 12/11/2025
			Verificar endereço SBF, Bloquear se veiculo possui WMS e ajuste para coontrole filial por parametro
*/
User function MT103FIM()
Local aArea	  	:= GetArea()											As Array
Local _cGrpMot 	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))		As Character	
//Local _cGrpPec 	:= AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033003"))		As Character

   	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot )
      zMontadora()
   Else
      zCaoaSp() //Executa o p.e. CaoaSp
   EndIf
   RestArea(aArea)
Return()

/*
==============================================================================================
Programa.:              zMontadora
Autor....:              Evandro Mariano
Data.....:              08/11/2022
Descricao / Objetivo:   Executa chamada Montadora
===============================================================================================
*/
Static Function zMontadora()
Local nOpcao		:= ParamIxb[1]
Local nConfirma		:= ParamIxb[2]
Local aArea			:= GetArea()
Local ctpImp        := ""
	ConOut("MT103FIM - INICIO")
	If FindFunction("U_CMVCOMVE") .And. nOpcao == 4 .And. nConfirma == 1 .And. MV_PAR17 == 2
		ctpImp := Posicione("SW6", 1, SF1->F1_FILIAL + SF1->F1_HAWB, "W6_XTIPIMP")		
		If Posicione("ZZ8", 1, FwxFilial("ZZ8") + ctpImp, "ZZ8_TIPO") = "000005"
			Processa({||U_CMVCOMVE(SF1->F1_FILIAL,SF1->F1_DOC,SF1->F1_SERIE,SF1->F1_FORNECE,SF1->F1_LOJA)},'Integrações','Concluindo Integrações - CAOA')
		EndIf
	EndIf
	 
	// tratamento para exclusao para o SAP
	If Findfunction("U_CMVSAP14")
		If PARAMIXB[1] == 5 .and. PARAMIXB[2] == 1 // exclusao e usuario confirmou a operacao
			U_CMVSAP14("1")
		Endif	
	endif

	If Findfunction("U_CMVCOM01")
		If (PARAMIXB[1] == 3 .or. PARAMIXB[1] == 4) .and. PARAMIXB[2] == 1 // (inclusao ou classificacao da nota) e usuario confirmou a operacao
			U_CMVCOM01()
		Endif
	Endif	

	// tratamento para gravacao das entidades contabeis
	If Findfunction("U_CMVSAP23")
		If (PARAMIXB[1] == 3 .or. PARAMIXB[1] == 4) .and. PARAMIXB[2] == 1 // (inclusao ou classificacao da nota) e usuario confirmou a operacao
			U_CMVSAP23()
		Endif
	Endif	
	
	// Insere dados adicionais da nota de entrada quando for nota de importacao cbu
	// EIC 108
	If Findfunction("U_ZEICF009") .and. nConfirma = 1 .And. nOpcao <> 5
		Processa({|| U_ZEICF009() }, 'EIC', 'Dados adicionais Doc Entrada (CD9)')		
	Endif


	// Insere dados adicionais da nota de entrada quando for nota DE CONTAINER "filha"
	// EIC 108
	If Vazio(SF1->F1_XMSGADI) = .F. .AND. nConfirma = 1
		If Findfunction("U_ZEICF017") 
			Processa({|| U_ZEICF017() }, 'EIC', 'Dados adicionais Doc Entrada (CD5)')		
		Endif
	Endif

	If findfunction("U_ZEICF033") .and. nConfirma = 1 .And. nOpcao <> 5 
        Processa({|| U_ZEICF033() }, 'EIC', 'Dados adicionais Doc Entrada (ICMS)')
    ENDIF

	If findfunction("U_ZEICF033") .and. nConfirma = 1 .And. nOpcao <> 5 
        Processa({|| U_ZEICF033() }, 'EIC', 'Dados adicionais Doc Entrada (ICMS)')
    ENDIF
	//GAP420  Alçada de emissao de nf no Protheu
    If nOpcao == 5 .And. nConfirma == 1 .And. ExisteSX2("ZZR") .And. FindFunction("U_ZFATF031_MVC") 
		Processa({||ZMT103FUMR()},'Solicitação Remessa','Atuaizando Solicitação de Remessa - CAOA')
    Endif 

	ConOut("MT103FIM - FIM")
	RestArea(aArea)
Return

/*
==============================================================================================
Programa.:              zCaoaSp
Autor....:              Evandro Mariano
Data.....:              08/11/2022
Descricao / Objetivo:   Executa chamada CaoaSp
===============================================================================================
*/
Static Function zCaoaSp()
//Local _cGrpMot 		:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))		As Character	
//Local _cGrpPec 		:= AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033003"))		As Character
Local nOpcao		:= ParamIxb[1]												As Numeric
Local nConfirma		:= ParamIxb[2]												As Numeric
Local aArea			:= GetArea()												As Array		
Local ctpImp        := ""														As Character
Local _cEnvRgLog    := Alltrim(Getmv("CMV_WSR034")) 							As Character	// Envia para RgLog - S/N (SIM/NAO) 
Local _cFilFRocha  	:= AllTrim(SuperGetMV("CMP_FIL301",,"2010033001"))			As Character		//

	ConOut("MT103FIM - INICIO")

	If FindFunction("U_CMVCOMVE") .And. nOpcao == 4 .And. nConfirma == 1 .And. MV_PAR17 == 2

		ctpImp := Posicione("SW6", 1, SF1->F1_FILIAL + SF1->F1_HAWB, "W6_XTIPIMP")		

		If Posicione("ZZ8", 1, FwxFilial("ZZ8") + ctpImp, "ZZ8_TIPO") = "000005"

			Processa({||U_CMVCOMVE(SF1->F1_FILIAL,SF1->F1_DOC,SF1->F1_SERIE,SF1->F1_FORNECE,SF1->F1_LOJA)},'Integrações','Concluindo Integrações - CAOA')
		EndIf
	EndIf
	
	// tratamento para exclusao para o SAP
	//If ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
	If !( AllTrim(FWCodFil()) $ _cFilFRocha )
		If findfunction("U_ZSAPF014")
			If PARAMIXB[1] == 5 .and. PARAMIXB[2] == 1 // exclusao e usuario confirmou a operacao
				U_ZSAPF014("1")
			Endif	
		Endif
	EndIf

	If findfunction("U_CMVCOM01")
		If (PARAMIXB[1] == 3 .or. PARAMIXB[1] == 4) .and. PARAMIXB[2] == 1 // (inclusao ou classificacao da nota) e usuario confirmou a operacao
			U_CMVCOM01()
		Endif
	Endif	

	// tratamento para gravacao das entidades contabeis
	//If ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
	If !( AllTrim(FWCodFil()) $ _cFilFRocha )
		If findfunction("U_ZSAPF023")
			If (PARAMIXB[1] == 3 .or. PARAMIXB[1] == 4) .and. PARAMIXB[2] == 1 // (inclusao ou classificacao da nota) e usuario confirmou a operacao
				U_ZSAPF023()
			Endif
		Endif	
	EndIf
	
	// Insere dados adicionais da nota de entrada quando for nota de importacao cbu
	// EIC 108
	If findfunction("U_ZEICF009") .and. nConfirma = 1 .And. nOpcao <> 5
		Processa({|| U_ZEICF009() }, 'EIC', 'Dados adicionais Doc Entrada (CD9)')		
	Endif


	// Insere dados adicionais da nota de entrada quando for nota DE CONTAINER "filha"
	// EIC 108
	If Vazio(SF1->F1_XMSGADI) = .F. .AND. nConfirma = 1
		If Findfunction("U_ZEICF017") 
			Processa({|| U_ZEICF017() }, 'EIC', 'Dados adicionais Doc Entrada (CD5)')		
		Endif
	Endif

	//If ( ( FwCodEmp() == "2020" .And. FwFilial() == "2001" ) .Or. ( FwCodEmp() == "9010" .And. FwFilial() == "HAD1" ) ) .And. nConfirma == 1 .And. _cEnvRgLog == "S" //Executa o p.e. somente para Barueri.
	If !( AllTrim(FWCodFil()) $ _cFilFRocha )  .And. nConfirma == 1 .And. _cEnvRgLog == "S"
    	If Findfunction("U_ZWSR010")
			Processa({|| U_ZWSR010(SF1->F1_DOC, SF1->F1_SERIE, SF1->F1_FORNECE, SF1->F1_LOJA, .F., SF1->F1_TIPO) }, 'Doc Entrada', 'Envia Integração RgLog')		
		Endif
	EndIf

	ConOut("MT103FIM - FIM")
	RestArea(aArea)
Return



//DAC - Deniso 22/08/2025
//GAP420  Alçada de emissao de nf no Protheu
//função para verificar e cancelar a nota de saida
Static Function ZMT103FUMR( )
Local _cAliasPesq  	:= GetNextAlias()								As CHARACTER
Local _cStatus		:= "4"											As CHARACTER  //Aguardando Devolução
Local _cMsg			:= ""											As CHARACTER

Begin Sequence
	//Carregar Retorno 
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
        SELECT ISNULL( ZZR.R_E_C_N_O_, 0) 		AS  NREGZZR
        FROM %Table:ZZR% ZZR
       	WHERE ZZR.%NotDel% 
            AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
            AND ZZR.ZZR_NFERET 	= %Exp:SF1->F1_DOC% 
            AND ZZR.ZZR_NFESER 	= %Exp:SF1->F1_SERIE% 
	EndSql
	//Caso não localize não preciso interagir com ZZR
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGZZR == 0
		Break
	EndIf	
	ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
	If ZZR->ZZR_STATUS  <> "5"  //Status de Retorno 
		_cMsg 		:= "Solicitação "+ZZR->ZZR_NUM+" referente ao Cancelamento da Nota de Retorno  "+SF1->F1_SERIE+"-"+SF1->F1_DOC+" esta com Status Atual "+ZZR->ZZR_STATUS+" não será atualizado o Status, cerificar ADM SISTEMAS !"
		_cStatus	:= ZZR->ZZR_STATUS   //Mantenho Status Atual
		FWAlertWarning(_cMsg,"ATENCAO")
	Else 	
		_cMsg 		:= "Liberação Solicitação "+ZZR->ZZR_NUM+" referente Nota de Retorno "+SF1->F1_SERIE+"-"+SF1->F1_DOC+" cancelada, Status Atual "+ZZR->ZZR_STATUS+" Solicitacao !"
	Endif 
	//Atualiza 
    RecLock('ZZR', .F.)
	ZZR->ZZR_NFERET		:= ""
	ZZR->ZZR_NFESER		:= ""
 	ZZR->ZZR_STATUS 	:= _cStatus 			//Status da operação Aguardando nota
	ZZR->(MsUnLock())
	//Gravar OBSMOV 
	U_ZFT31GRVO( _cMsg )   //ZFAT31B
End Sequence
If !Empty(_cMsg)	
    U_ZGenConOut("MT103FIM "+_cMsg,"ZMT103FUMR")
Endif 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return Nil

