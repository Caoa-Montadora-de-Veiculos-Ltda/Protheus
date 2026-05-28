/* =====================================================================================
Programa.:              IDI154MNU
Autor....:              CAOA - Valter Carvalho
Data.....:              15/11/2021
Descricao / Objetivo:   Cria um menu na tela de REceb. importação.
Doc. Origem:            
Solicitante:            CAOA - Montadora - Anápolis
Uso......:              
===================================================================================== */

//  User Function IDI154MNU()
User Function IDI154MNU()
Local aArea    := GetArea()
Local _aRes    := {}
Local _cGrpMot := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
		_aRes := { {"Gerar NF filhas Container (CAOA)", "U_ZEICF015()", 0 , 3} }
	//Else
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
		_aRes := zCaoaSp() //Executa o p.e. CaoaSp
	EndIf
	RestArea(aArea)

Return(_aRes)

    /*
==============================================================================================
Programa.:              zMontadora
Autor....:              Evandro Mariano
Data.....:              08/11/2022
Descricao / Objetivo:   Executa chamada Montadora
===============================================================================================
*/
Static Function zCaoaSp()
Local cMsg          := "Container"
Local aRes          := {}
Local aSubMenu      := {}
Local _cFilFRocha   := AllTrim(SuperGetMV("CMP_FIL301 ",,"2010033001"))

     //If ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
     If ( AllTrim(FWCodFil()) $ _cFilFRocha ) //FRANCO DA ROCHA  GAP474      
          cMsg := "Caixas"
          aadd(aSubMenu , {"Por Container", "U_ZEICF015(.F.)", 0 , 3})
          aadd(aSubMenu , {"Por Caixas"   , "U_ZEICF015(.T.)", 0 , 3})
          
          //aRes  := { {"Gerar NF filhas Container/Caixas (CAOA) ", aSubMenu, 0 , 9} }
          
          aAdd(aRes, { "Gerar NF filhas Container/Caixas (CAOA) ", aSubMenu, 0 , 9 })
          aAdd(aRes, { "Validar - Planilha X Campos do processo ", "U_ZEICF035(.T.)", 0 , 9 })

     Else
          aRes  := { {"Gerar NF filhas Container (CAOA)",  "U_ZEICF015(.F.)", 0 , 3} }
     EndIf
     
Return(aRes)
