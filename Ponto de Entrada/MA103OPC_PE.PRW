/* =====================================================================================
Programa.: MA103OPC
Autor....: CAOA - Valter Carvalho
Data.....: 15/11/2021
Descricao / Objetivo: Cria um menu na tela de dpcumento de entrada para classificar notas fiscais filhas.
Doc. Origem:
Solicitante: CAOA - Montadora - Anápolis
Uso......:
=====================================================================================
 */
User Function MA103OPC()
Local _aRes := {}
Local _cGrpMot      := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec      := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))
Local _cFilFRocha 	:= AllTrim(SuperGetMV("CMP_FIL301",,"2010033001"))


     //If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
          _aRes        :={{"Caoa - Classf/desbloquer NF EIC" , "U_ZEICF018( 'MAE' )" , 0 , 3}}
     //ElseIf ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
	ElseIf ( AllTrim(FWCodFil()) $ _cFilFRocha ) //FRANCO DA ROCHA 
          _aRes        :={{"Caoa - Classf por Container" , "U_ZMTF103A()" , 0 , 3}}
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA E OUTRAS PECAS GAP474
          _aRes       :={{"Caoa - Classf/desbloquer NF EIC" , "U_ZEICF018( 'MAE' )" , 0 , 3},;
                         {"Caoa - Integrar NFiscal RgLog"   , "U_ZWSR010(SF1->F1_DOC,SF1->F1_SERIE,SF1->F1_FORNECE,SF1->F1_LOJA, .T.)", 0, 3 },;
                         {"Caoa - Verif.Integração RgLog"   , "U_ZCOMF047(SF1->F1_DOC,SF1->F1_SERIE,SF1->F1_TIPO,SF1->F1_FORNECE,SF1->F1_LOJA,.T.)", 0, 3 } }
     EndIf

Return(_aRes)
