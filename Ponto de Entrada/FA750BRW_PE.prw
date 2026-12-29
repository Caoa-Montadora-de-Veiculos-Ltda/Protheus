#Include "Protheus.ch"
 ///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
/*/FA750BRW
Ponto de Entrada para adicionar rotinas no Outras Acoes da Funcoes Contas a Pagar.	
MIT    : GAP 15 - FILTROS E RELATORIOS CONTAS A PAGAR - MIT041 
Author : Rodrigo Salomao   
Since  : 14/04/2025 
Link   : https://terminaldeinformacao.com/knowledgebase/ponto-de-entrada-fa750brw/     


Alteracoes:
- 19/01/2026 - Patini - Removido submenu intermediario "Alt. Campos em Massa" para exibir
                        diretamente as 7 opes ao posicionar o mouse em "Alteracoes em Massa"
- 03/12/2026 - Joni (TOTVS) - Chamado 001027 (ID248/MIT044): Transferência de Aprovador e Histórico de Transferências (fonte F0124801)
- 09/12/2026 - Joni (TOTVS) - Chamado 001054 (MIT031 TSC, cenário 246): Específicos CAOA > Transf. Saldos entre Carteiras, com FS_TSCATV ligado
/*/
///////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////////
User Function FA750BRW()
   
   	Local aArea     := FWGetArea()
    Local aRotina   := {}
    Local aSubRot   := {}
    Local aSubRot1  := {}
    Local aSubRot2  := {}
    Local aOperac4  := {} // Criando o submenu "Operaes"
    Local aOperac2  := {} // Criando o submenu "Operaes"
	//Local aOperac3 	:= {}
	Local aOperac5 	:= {}
	Local _lUsrCan


	_lUsrCan  := RetCodUsr() $ AllTrim(SuperGetMv("CAOA_PROR1",.F.,"002351|002311"))

    ///Adiciona as Sub-Rotinas 
    aAdd(aSubRot  , {"Utilizar  Layout"                            , "U_UltLay()"     , 0, 1}) 
    aAdd(aSubRot  , {"Importar  Layout"                            , "U_ImpLay()"     , 0, 2})

	///Adiciona a Rotina no Menu com as Sub-Rotinas
	//aAdd(aRotina  , {"Consultas a pagar CAOA"                      , aSubRot          , 0, 1})

    aAdd(aSubRot1 , {"Posiçãao de fornecedores                     ", "FINR350()"      , 0, 1})
    aAdd(aSubRot1 , {"Titulos a pagar                             ", "FINR150()"      , 0, 2})
    aAdd(aSubRot1 , {"Titulos a pagar com retencao de impostos    ", "FINR855()"      , 0, 3})
    aAdd(aSubRot1 , {"Retenção de impostos                        ", "FINR865()"      , 0, 4})
    
    aAdd(aSubRot2 , {"Posição de fornecedores                     ", "U_XXFINR150()"  , 0, 1})
    
    ///Adiciona a Rotina no Menu com as Sub-Rotinas
    aAdd(aRotina  , {"Consultas a pagar CAOA"                      , aSubRot          , 0, 1})
    aAdd(aRotina  , {"Relatórios default"                          , aSubRot1         , 0, 1})
    aAdd(aRotina  , {"Relatório especifico CAOA"                   , aSubRot2         , 0, 1})

	// Adicionando op??es ao submenu "Opera??es"
	aAdd( aOperac2, {"Extração Registros s/ Cod Barras"            ,"U_ZFIN003B"      , 0 , 4, 0, Nil } )
	aAdd( aOperac2, {"Processar Arquivo c/ Cod Barras"             ,"U_ZFIN003A"      , 0 , 4, 0, Nil } )

	aAdd( aOperac4, {"Natureza CAOA"			                   ,"U_EvsCAmpo(1)"   , 0 , 4, 0, Nil } )
	aAdd( aOperac4, {"Bloqueio"					                   ,"U_EvsCAmpo(2)"   , 0 , 4, 0, Nil } )
	aAdd( aOperac4, {"Desbloqueio"				                   ,"U_EvsCAmpo(3)"   , 0 , 4, 0, Nil } )
	aAdd( aOperac4, {"Outros Campos"			                   ,"U_EvsCAmpo(4)"   , 0 , 4, 0, Nil } )
	aAdd( aOperac4, {"Carga de Codigo de Barras"                   ,aOperac2          , 0 , 0, 0, Nil } )

	aAdd( aOperac5, {"Prorrogação ou Antecipação"		           ,"U_EvsProrr"      , 0 , 4, 0, Nil } )

	If _lUsrCan
		aAdd( aOperac5, {"Dt.Limite de Prorrog/Antecip"	           ,"U_ParProrr"      , 0 , 4, 0, Nil } )
	Endif

	aAdd( aOperac4, {"Alteração de Vencimento"			           ,aOperac5	 	  , 0 , 0, 0, Nil } )
	aAdd( aOperac4, {"Alteração Conta Bancária Fornecedor"		   ,"U_EVSPORTT()"    , 0 , 4, 0, NIL } )

	// Adicionando o menu "Alteracoes em Massa" diretamente com todas as opes
	aAdd(aRotina, {"Alterações em Massa"                           , aOperac4   	  , 0 , 0, 0, NIL } )
	aAdd(aRotina, {"Workflow E-mail p/ Fornecedor"                 ,"U_ZFINF052"	  , 0 , 4, 0, Nil } )
	//aAdd(aRotina, {"Gera dados bancarios PA"                       ,"U_F0119901"	  , 0 , 4, 0, Nil } ) // Chamado 000464 - Removido do menu
	aAdd(aRotina, {"*Audit Trail" 								   ,"U_ZGENAUDIT('SE2', SE2->(RECNO()))", 0 , 4, 0, Nil })
	//Botco Contas a Pagar
	aAdd(aRotina  , {"Gera CR"                     				   , "u_xGerCR()"     , 0, 1} )
	//Chamado 001027 (MIT044): transferência pontual de aprovador do WF de títulos manuais
	aAdd(aRotina, {"Transferência de Aprovador"                    ,"U_F0124801('SE2',1)", 0 , 2, 0, Nil })
	aAdd(aRotina, {"Histórico de Transferências"                   ,"U_F0124801('SE2',2)", 0 , 2, 0, Nil })
	//Chamado 001054 (MIT031 TSC): Transferência de Saldos entre Carteiras, só com o parâmetro FS_TSCATV ligado
	If SuperGetMV("FS_TSCATV", .F., .F.)
		aAdd(aRotina, {"Específicos CAOA", {{"Transf. Saldos entre Carteiras"	,"U_F0192730('P')", 0 , 2, 0, Nil }, ;
		                                    {"Rastreabilidade / Cancelar baixa"	,"U_F0192735()"   , 0 , 2, 0, Nil }}, 0 , 0, 0, Nil })
	EndIf
	
    FWRestArea(aArea)

Return aRotina
