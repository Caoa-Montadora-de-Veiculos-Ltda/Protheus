#Include "Totvs.ch"

/*/{Protheus.doc} PE_MT120INC
Ponto de entrada MT120CPO - Manipulacao dos campos do array aCols da SC e Contrato de Parceria (ITENS)
Chama a funcao F0246301 para preencher o frete do contrato antes do calculo da base do ICMS
@type Function
@author Leonardo Barboza Ribeiro Leite
@since 16/12/2025
@version 1.0
@return Array, Array com os campos que devem ser tratados (pode ser modificado)
/*/
User Function MT120CPO()

	Local aArea as array
	Local aCpo  := paramixb[1]

	If ! FwIsInCallStack("CN121ENCERR") // 000726
		aArea := fwGetArea()
		// Chama a funcao que preenche o frete do contrato
		U_F0246301()
		fwRestArea(aArea)
	Endif

Return aCpo
